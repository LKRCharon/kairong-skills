#!/usr/bin/env perl
use strict;
use warnings;
use FindBin;
use lib "$FindBin::Bin/lib";
use WetypeTheme qw(load_theme hex_rgb);

my ($arch, $path, $build, $theme_name) = @ARGV;
$build //= '684';
my $theme = load_theme($theme_name // 'rosePink');
die "usage: patch_wetype_684_main.pl arm64|x86_64 THIN_WETYPE_EXECUTABLE [684|689|697] [THEME]\n"
    unless $arch && $path && ($arch eq 'arm64' || $arch eq 'x86_64');

die "unsupported native patch profile: $build\n" unless $build eq '684' || $build eq '689' || $build eq '697';

# Build 689 retains these color encodings at different thin-file offsets.
my %offsets_689 = $arch eq 'arm64'
    ? (
        0x10c004 => 0x10d78c,
        0x10c008 => 0x10d790,
        0x10c00c => 0x10d794,
        0x10c010 => 0x10d798,
        0x6c757c => 0x6e5af8,
        0x2cfeee0 => 0x2d1fea0,
        0x2cfeee8 => 0x2d1fea8,
        0x2cf28c0 => 0x2d137b0,
        0x2cf28c8 => 0x2d137b8,
        0x2cf28d0 => 0x2d137c0,
    )
    : (
        0x11f8af => 0x12165f,
        0x6fd560 => 0x71ef60,
        0x1c1a6e => 0x1c5a7e,
        0x1c1f36 => 0x1c5f46,
        0x1c1a94 => 0x1c5aa4,
        0x1c1f5c => 0x1c5f6c,
        0x1c2b54 => 0x1c6b64,
        0x1c2ce5 => 0x1c6cf5,
        0x76adbb => 0x78c54b,
        0x1ff52b8 => 0x2019258,
        0x1ff52c0 => 0x2019260,
        0x1fe9538 => 0x200d438,
        0x1fe9540 => 0x200d440,
        0x1fe9548 => 0x200d448,
    );

my %offsets_697 = $arch eq 'arm64'
    ? (
        0x10c004 => 0x1111c8,
        0x10c008 => 0x1111cc,
        0x10c00c => 0x1111d0,
        0x10c010 => 0x1111d4,
        0x6c757c => 0x74fec8,
        0x2cfeee0 => 0x2e4a2d0,
        0x2cfeee8 => 0x2e4a2d8,
        0x2cf28c0 => 0x2e3d440,
        0x2cf28c8 => 0x2e3d448,
        0x2cf28d0 => 0x2e3d450,
    )
    : (
        0x11f8af => 0x124a5f,
        0x6fd560 => 0x79c100,
        0x1c1a6e => 0x1cce9e,
        0x1c1f36 => 0x1cd366,
        0x1c1a94 => 0x1ccec4,
        0x1c1f5c => 0x1cd38c,
        0x1c2b54 => 0x1cdf84,
        0x1c2ce5 => 0x1ce115,
        0x76adbb => 0x80a8fb,
        0x1ff52b8 => 0x2147768,
        0x1ff52c0 => 0x2147770,
        0x1fe9538 => 0x213b288,
        0x1fe9540 => 0x213b290,
        0x1fe9548 => 0x213b298,
    );

open my $fh, '+<:raw', $path or die "$path: $!\n";
local $/;
my $data = <$fh>;

sub patch_bytes {
    my ($offset, $old, $new, $label) = @_;
    if ($build eq '689') {
        $offset = $offsets_689{$offset} // die sprintf("no 689 native patch offset for 0x%x\n", $offset);
    } elsif ($build eq '697') {
        $offset = $offsets_697{$offset} // die sprintf("no 697 native patch offset for 0x%x\n", $offset);
    }
    my $actual = substr($data, $offset, length($old));
    return 0 if $actual eq $new;
    die sprintf("%s: unexpected bytes at 0x%x for %s (got %s, expected %s)\n",
        $path, $offset, $label, unpack('H*', $actual), unpack('H*', $old))
        unless $actual eq $old;
    substr($data, $offset, length($old), $new);
    return $offset;
}

sub patch_ascii_at {
    my ($offset, $old, $new, $label) = @_;
    my $changed = patch_bytes($offset, $old, $new, $label);
    print "patched $build $label at " . sprintf('0x%x', $changed)
        . ": $old -> $new\n" if $changed;
}

sub double_bytes {
    my ($channel) = @_;
    return pack('d', $channel / 255);
}

sub patch_channel {
    my ($offset, $old_channel, $new_channel, $label) = @_;
    patch_bytes(
        $offset,
        double_bytes($old_channel),
        double_bytes($new_channel),
        $label,
    );
}

if ($arch eq 'arm64') {
    # VModeMenuItemView.updateLayer builds #00B176 with MOVK fragments;
    # there is no ASCII color literal for this ARM64 path.
    my @target = @{ $theme->{nativeMenuArm64} };
    my @source = qw(600486d2 0046a8f2 20e6c6f2 c006e0f2);
    for my $index (0 .. $#source) {
        patch_bytes(0x10c004 + 4 * $index, pack('H*', $source[$index]), pack('H*', $target[$index]),
            "V-menu string fragment " . ($index + 1));
    }
} else {
    # The x86_64 slice stores these colors as fixed-position ASCII literals.
    patch_ascii_at(0x11f8af, '#00B176', $theme->{nativeCandidate}, 'x86 V-menu selected state');
    patch_ascii_at(0x6fd560, '#23C891', $theme->{nativeAccent}, 'x86 native accent');
    patch_ascii_at(0x1c1a6e, '#62c999', $theme->{nativeVoiceAccentLight}, 'x86 native voice accent light 1');
    patch_ascii_at(0x1c1f36, '#62c999', $theme->{nativeVoiceAccentLight}, 'x86 native voice accent light 2');
    patch_ascii_at(0x1c1a94, '#34C759', $theme->{nativeVoiceAccent}, 'x86 native voice accent 1');
    patch_ascii_at(0x1c1f5c, '#34C759', $theme->{nativeVoiceAccent}, 'x86 native voice accent 2');
    patch_ascii_at(0x1c2b54, '#34C759', $theme->{nativeVoiceAccent}, 'x86 native voice accent 3');
    patch_ascii_at(0x1c2ce5, '#34C759', $theme->{nativeVoiceAccent}, 'x86 native voice accent 4');
}

# VoiceRippleView passes RGB doubles to a shared initializer. Its top
# red is normally zeroed in a register instead of loaded from data.
if ($theme->{voiceTopRed} == 255 && $arch eq 'arm64') {
    # Replace movi d0, #0 with fmov d0, #1.0.
    patch_bytes(0x6c757c, pack('H*', '00e4002f'), pack('H*', '00106e1e'), 'voice top red');
} elsif ($theme->{voiceTopRed} == 255 && $arch eq 'x86_64') {
    # Load 1.0 from the alignment padding, pop rbp, and jump to the
    # same initializer. The short jump skips the inline double.
    patch_bytes(0x76adbb,
        pack('H*', '0f57c05de93c0000006666662e0f1f840000000000'),
        pack('H*', 'f20f1005030000005deb3a000000000000f03f6690'),
        'voice top red and alignment padding');
} elsif ($arch eq 'arm64') {
    patch_bytes(0x6c757c, pack('H*', '00e4002f'), pack('H*', '00e4002f'), 'voice top red');
} else {
    my $original = pack('H*', '0f57c05de93c0000006666662e0f1f840000000000');
    patch_bytes(0x76adbb, $original, $original, 'voice top red and alignment padding');
}

my $voice_top = hex_rgb($theme->{voiceGradient}[0]);
my $voice_bottom = hex_rgb($theme->{voiceGradient}[1]);
my @top_channels = (
    [0x2cfeee0, 212, $voice_top->[1], 'voice top green'],
    [0x2cfeee8, 142, $voice_top->[2], 'voice top blue'],
);
my @bottom_channels = (
    [0x2cf28c0, 35, $voice_bottom->[0], 'voice bottom red'],
    [0x2cf28c8, 200, $voice_bottom->[1], 'voice bottom green'],
    [0x2cf28d0, 145, $voice_bottom->[2], 'voice bottom blue'],
);

if ($arch eq 'x86_64') {
    @top_channels = (
        [0x1ff52b8, 212, $voice_top->[1], 'voice top green'],
        [0x1ff52c0, 142, $voice_top->[2], 'voice top blue'],
    );
    @bottom_channels = (
        [0x1fe9538, 35, $voice_bottom->[0], 'voice bottom red'],
        [0x1fe9540, 200, $voice_bottom->[1], 'voice bottom green'],
        [0x1fe9548, 145, $voice_bottom->[2], 'voice bottom blue'],
    );
}

for my $channel (@top_channels, @bottom_channels) {
    patch_channel(@$channel);
}

seek $fh, 0, 0 or die "$path: seek failed: $!\n";
print {$fh} $data or die "$path: write failed: $!\n";
truncate $fh, length($data) or die "$path: truncate failed: $!\n";
close $fh or die "$path: close failed: $!\n";
print "patched $build $arch native colors: $path\n";
