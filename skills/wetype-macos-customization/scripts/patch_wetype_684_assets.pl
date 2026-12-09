#!/usr/bin/env perl
use strict;
use warnings;
use FindBin;
use lib "$FindBin::Bin/lib";
use WetypeTheme qw(load_theme hex_rgb);

my ($path, $theme_name, $build) = @ARGV;
$build //= '684';
my $theme = load_theme($theme_name // 'rosePink');
die "usage: patch_wetype_684_assets.pl ASSETS_CAR [THEME] [684|689|697]\n" unless $path;
die "unsupported Assets.car patch profile: $build\n"
    unless $build eq '684' || $build eq '689' || $build eq '697';

open my $fh, '+<:raw', $path or die "$path: $!\n";
local $/;
my $data = <$fh>;

sub patch_double {
    my ($offset, $old_hex, $new_hex, $label) = @_;
    my $old = pack('H*', $old_hex);
    my $new = pack('H*', $new_hex);
    my $actual = substr($data, $offset, length($old));
    return if $actual eq $new;
    die sprintf("%s: unexpected bytes at 0x%x for %s (got %s, expected %s)\n",
        $path, $offset, $label, unpack('H*', $actual), $old_hex)
        unless $actual eq $old;
    substr($data, $offset, length($old), $new);
}

sub double_hex {
    return unpack('H*', pack('d', $_[0]));
}

sub patch_color_record {
    my ($offset, $old, $new, $label) = @_;
    for my $channel (0 .. 2) {
        patch_double(
            $offset + $channel * 8,
            double_hex($old->[$channel] / 255),
            double_hex($new->[$channel] / 255),
            "$label RGB[$channel]",
        );
    }
}

# Builds 684, 689, and 697 store named colors as four consecutive normalized doubles (RGBA); 697 uses its own record offsets.
# Patch only the RGB tuple; alpha stays 1. Every record start was cross-checked
# against assetutil's name, appearance, and color-component output.
my $named = $theme->{namedColors};
my @v_menu_records_684 = (
    [0x6ab3f4, [0, 177, 118], hex_rgb($named->{candidate}), 'bg03 default selected state'],
    [0x73a7a4, [0, 177, 118], hex_rgb($named->{candidate}), 'bg03 Aqua selected state'],
    [0x7389f4, [0, 168, 111], hex_rgb($named->{candidate}), 'bg03 dark selected state'],
    [0x6ab784, [22, 172, 102], hex_rgb($named->{candidateAlt}), 'bc16 default selected state'],
    [0x73a674, [22, 172, 102], hex_rgb($named->{candidateAlt}), 'bc16 Aqua selected state'],
    [0x738eb4, [0, 212, 142], hex_rgb($named->{candidateDark}), 'bc16 dark selected state'],
    [0x6abfd4, [232, 247, 240], hex_rgb($named->{background}), 'bg02 default V-menu background'],
    [0x73a544, [232, 247, 240], hex_rgb($named->{background}), 'bg02 Aqua V-menu background'],
    [0x6ac494, [35, 200, 145], hex_rgb($named->{accent}), 'bg04 default V-menu accent'],
    [0x739a94, [35, 200, 145], hex_rgb($named->{accent}), 'bg04 dark V-menu accent'],
    [0x73b844, [35, 200, 145], hex_rgb($named->{accent}), 'bg04 Aqua V-menu accent'],
);
my @v_menu_records_697 = (
    [0x6ae344, [0, 177, 118], hex_rgb($named->{candidate}), 'bg03 default selected state'],
    [0x73d9c4, [0, 177, 118], hex_rgb($named->{candidate}), 'bg03 Aqua selected state'],
    [0x73bc14, [0, 168, 111], hex_rgb($named->{candidate}), 'bg03 dark selected state'],
    [0x6ae6d4, [22, 172, 102], hex_rgb($named->{candidateAlt}), 'bc16 default selected state'],
    [0x73d894, [22, 172, 102], hex_rgb($named->{candidateAlt}), 'bc16 Aqua selected state'],
    [0x73c0d4, [0, 212, 142], hex_rgb($named->{candidateDark}), 'bc16 dark selected state'],
    [0x6aef24, [232, 247, 240], hex_rgb($named->{background}), 'bg02 default V-menu background'],
    [0x73d764, [232, 247, 240], hex_rgb($named->{background}), 'bg02 Aqua V-menu background'],
    [0x6af3e4, [35, 200, 145], hex_rgb($named->{accent}), 'bg04 default V-menu accent'],
    [0x73ccb4, [35, 200, 145], hex_rgb($named->{accent}), 'bg04 dark V-menu accent'],
    [0x73ea64, [35, 200, 145], hex_rgb($named->{accent}), 'bg04 Aqua V-menu accent'],
);
my @v_menu_records = $build eq '697' ? @v_menu_records_697 : @v_menu_records_684;
for my $record (@v_menu_records) {
    patch_color_record(@$record);
}

seek $fh, 0, 0 or die "$path: seek failed: $!\n";
print {$fh} $data or die "$path: write failed: $!\n";
truncate $fh, length($data) or die "$path: truncate failed: $!\n";
close $fh or die "$path: close failed: $!\n";
print "patched Assets.car candidate and V-menu colors: $path\n";
