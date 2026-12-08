#!/usr/bin/perl
use strict;
use warnings;
use FindBin;
use lib "$FindBin::Bin/lib";
use POSIX qw(floor);
use WetypeTheme qw(load_theme hex_rgb);

my ($mode, $build, $arch, $path, $theme_name) = @ARGV;
die "usage: $0 patch|verify 657|684|689|697 arm64|x86_64 THIN_APP_FILE THEME\n"
    unless defined $theme_name && defined $path
        && defined $mode && ($mode eq 'patch' || $mode eq 'verify')
        && defined $arch && ($arch eq 'arm64' || $arch eq 'x86_64');

# These six offsets were originally mistaken for raw ARGB bytes. In Dart
# 3.3.4 they hold negative signed Color values encoded with Write<int64_t>.
# The c0 following each value is a separate serialized value and is preserved.
my %offsets = (
    657 => {
        arm64  => [0x4e336d, 0x4e3372, 0x4e3385, 0x4e329e, 0x4e32e4, 0x4e338a],
        x86_64 => [0x51d84f, 0x51d854, 0x51d867, 0x51d780, 0x51d7c6, 0x51d86c],
    },
    684 => {
        arm64  => [0x4eb60b, 0x4eb610, 0x4eb61f, 0x4eb538, 0x4eb582, 0x4eb624],
        x86_64 => [0x525af8, 0x525afd, 0x525b0c, 0x525a25, 0x525a6f, 0x525b11],
    },
    689 => {
        arm64  => [0x4eb007, 0x4eb00c, 0x4eb01b, 0x4eaf34, 0x4eaf7e, 0x4eb020],
        x86_64 => [0x525533, 0x525538, 0x525547, 0x525460, 0x5254aa, 0x52554c],
    },
    697 => {
        arm64  => [0x522b6d, 0x522b72, 0x522b81, 0x522a56, 0x522aa0, 0x522b86],
        x86_64 => [0x561032, 0x561037, 0x561046, 0x560f1b, 0x560f65, 0x56104b],
    },
);
die "unsupported AOT snapshot profile: $build $arch\n"
    unless defined $build && ref($offsets{$build}) eq 'HASH'
        && ref($offsets{$build}{$arch}) eq 'ARRAY';

my $theme = load_theme($theme_name);
my @source = ('#23C891', '#00A86F', '#00B176', '#00D48E', '#16AC66', '#E8F7F0');
# Preserve older build snapshots until their matching runtime/serialization has
# been confirmed on those builds. Build 697 was decoded and checked visually.
my @target = $build eq '697' ? (
    $theme->{settingsAccent},
    $theme->{settingsAccentDark},
    $theme->{appearanceSelectedBackground},
    $theme->{appearanceSelectedBackgroundDark},
    $theme->{namedColors}{candidateAlt},
    $theme->{paleBackground},
) : @source;

sub dart_signed_color {
    my ($color, $width) = @_;
    my $rgb = hex_rgb($color);
    # The AOT snapshot stores these opaque ARGB values as negative int32s,
    # sign-extended to int64. Dart 3.3.4 uses 7-bit chunks and a final +0xc0.
    my $value = (($rgb->[0] << 16) | ($rgb->[1] << 8) | $rgb->[2]) - 0x1000000;
    my @out;
    while ((defined $width && @out < $width - 1)
            || (!defined $width && ($value < -64 || $value > 63))) {
        push @out, $value & 0x7f;
        $value = floor($value / 128);
    }
    die "color value does not fit its snapshot width: $color\n"
        if $value < -64 || $value > 63;
    push @out, $value + 0xc0;
    return pack('C*', @out);
}

# Independent known values include the historically working 684 macBlue
# target. Fail before touching a file if a later refactor changes the codec.
for my $fixture (
    ['#23C891', undef, '11110fb9'],
    ['#007AFF', 4, '7f7501b8'],
    ['#D92D70', 4, '705a64be'],
    ['#FFF0F5', 4, '75617fbf'],
) {
    my ($color, $width, $expected) = @$fixture;
    die "Dart color encoding self-check failed for $color\n"
        unless unpack('H*', dart_signed_color($color, $width)) eq $expected;
}

open my $fh, $mode eq 'patch' ? '+<:raw' : '<:raw', $path
    or die "$path: $!\n";
local $/;
my $data = <$fh>;
die "$path: not a little-endian 64-bit Mach-O file\n"
    unless length($data) >= 8 && unpack('V', substr($data, 0, 4)) == 0xfeedfacf;
my $expected_cpu = $arch eq 'arm64' ? 0x0100000c : 0x01000007;
die "$path: architecture does not match $arch\n"
    unless unpack('V', substr($data, 4, 4)) == $expected_cpu;

my @pending;
for my $i (0 .. $#source) {
    my $offset = $offsets{$build}{$arch}[$i];
    my $old = dart_signed_color($source[$i]);
    # Read<int64_t> accepts redundant sign-extension chunks. Keep the source
    # width even when the canonical encoding of the target would be shorter.
    my $new = dart_signed_color($target[$i], length($old));
    die "color encoding changes snapshot length for $target[$i]\n"
        unless length($old) == length($new);
    my $actual = substr($data, $offset, length($old) + 1);
    die sprintf("%s: unexpected snapshot value at 0x%x (got %s)\n",
        $path, $offset, unpack('H*', $actual))
        unless $actual eq $new . "\xc0"
            || ($mode eq 'patch' && $actual eq $old . "\xc0");
    push @pending, [$offset, $old, $new] if $actual eq $old . "\xc0" && $old ne $new;
}

if ($mode eq 'patch' && @pending) {
    for my $patch (@pending) {
        substr($data, $patch->[0], length($patch->[1]), $patch->[2]);
    }
    seek($fh, 0, 0) or die "$path: seek failed: $!\n";
    print {$fh} $data or die "$path: write failed: $!\n";
    truncate($fh, length($data)) or die "$path: truncate failed: $!\n";
}
close $fh or die "$path: close failed: $!\n";
print "Dart AOT snapshot colors $mode: WeType $build ($arch), theme=$theme_name\n";
