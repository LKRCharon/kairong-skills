package WetypeTheme;

use strict;
use warnings;
use Exporter qw(import);
use File::Basename qw(dirname);
use File::Spec;
use JSON::PP qw(decode_json);

our @EXPORT_OK = qw(load_theme load_svg_counts hex_rgb color_to_argb_le_bytes);
my $presets;

sub _load_presets {
    return $presets if $presets;
    my $path = File::Spec->catfile(dirname(__FILE__), '..', '..', 'references', 'theme-palettes.js');
    open my $fh, '<:raw', $path or die "$path: $!\n";
    local $/;
    my $source = <$fh>;
    close $fh or die "$path: close failed: $!\n";
    $source =~ s/\A\s*window\.WETYPE_THEME_PRESETS\s*=\s*//;
    $source =~ s/;\s*\z//;
    $presets = decode_json($source);
    die "$path: missing theme presets\n" unless ref($presets) eq 'HASH';
    return $presets;
}

sub load_theme {
    my ($name) = @_;
    die "missing WeType theme name\n" unless defined $name && length $name;
    my $preset = _load_presets()->{$name};
    die "unknown WeType theme '$name'\n" unless ref($preset) eq 'HASH';
    _validate_theme($name, $preset);
    return $preset;
}

sub _validate_theme {
    my ($name, $theme) = @_;
    for my $field (qw(nativeCandidate nativeAccent appearanceSelectedBackground appearanceSelectedForeground)) {
        hex_rgb($theme->{$field});
    }
    die "$name: appearanceSelectedBackground must match nativeCandidate\n"
        unless $theme->{appearanceSelectedBackground} eq $theme->{nativeCandidate};
    die "$name: selected preview text contrast must be at least 3:1\n"
        unless _contrast_ratio(
            $theme->{appearanceSelectedForeground},
            $theme->{appearanceSelectedBackground},
        ) >= 3;
    die "$name: settingsAccent must match nativeAccent\n"
        unless $theme->{settingsAccent} eq $theme->{nativeAccent};
    if ($theme->{snapshot}) {
        hex_rgb($theme->{appearanceSelectedBackgroundDark});
        die "$name: snapshot base must be the selected candidate color\n"
            unless color_to_argb_le_bytes($theme->{appearanceSelectedBackground})
                eq color_to_argb_le_bytes($theme->{nativeCandidate});
        die "$name: snapshot deep color must match namedColors.candidateDark\n"
            unless color_to_argb_le_bytes($theme->{appearanceSelectedBackgroundDark})
                eq color_to_argb_le_bytes($theme->{namedColors}{candidateDark});
    }
    for my $field (qw(appearance phonePreview toolbarPreview)) {
        die "$name: $field must contain four color stops\n"
            unless ref($theme->{$field}) eq 'ARRAY' && @{ $theme->{$field} } == 4;
        hex_rgb($_) for @{ $theme->{$field} };
    }
    for my $field (qw(voiceGradient buttonGradient)) {
        die "$name: $field must contain two color stops\n"
            unless ref($theme->{$field}) eq 'ARRAY' && @{ $theme->{$field} } == 2;
        hex_rgb($_) for @{ $theme->{$field} };
    }
}

sub load_svg_counts {
    my ($build) = @_;
    my $counts = _load_presets()->{svgCounts}{$build};
    die "no SVG count profile for build '$build'\n" unless ref($counts) eq 'HASH';
    return $counts;
}

sub hex_rgb {
    my ($hex) = @_;
    die "invalid RGB color: " . (defined $hex ? $hex : '<undefined>') . "\n"
        unless defined $hex && $hex =~ /\A#[0-9A-Fa-f]{6}\z/;
    return [ map { hex($_) } ($hex =~ /\A#(..)(..)(..)\z/) ];
}

sub color_to_argb_le_bytes {
    my ($hex) = @_;
    my $rgb = hex_rgb($hex);
    return unpack('H*', pack('C4', $rgb->[2], $rgb->[1], $rgb->[0], 255));
}

sub _contrast_ratio {
    my ($foreground, $background) = @_;
    my $fg = _relative_luminance($foreground);
    my $bg = _relative_luminance($background);
    my ($lighter, $darker) = $fg > $bg ? ($fg, $bg) : ($bg, $fg);
    return ($lighter + 0.05) / ($darker + 0.05);
}

sub _relative_luminance {
    my ($hex) = @_;
    my $rgb = hex_rgb($hex);
    my @linear = map {
        my $channel = $_ / 255;
        $channel <= 0.04045 ? $channel / 12.92 : (($channel + 0.055) / 1.055) ** 2.4;
    } @$rgb;
    return 0.2126 * $linear[0] + 0.7152 * $linear[1] + 0.0722 * $linear[2];
}

1;
