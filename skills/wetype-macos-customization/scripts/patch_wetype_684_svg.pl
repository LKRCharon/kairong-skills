#!/usr/bin/env perl
use strict;
use warnings;
use File::Find qw(find);
use FindBin;
use lib "$FindBin::Bin/lib";
use WetypeTheme qw(load_theme load_svg_counts);

my ($root, $theme_name, $build) = @ARGV;
$build //= '684';
my $theme = load_theme($theme_name // 'rosePink');
my $expected = load_svg_counts($build);
die "usage: patch_wetype_684_svg.pl FLUTTER_ASSETS_ROOT [THEME] [684|689|697]\n" unless $root;

my %replacements = %{ $theme->{svgMap} };
my %target_expected;
for my $old (keys %replacements) {
    $target_expected{$replacements{$old}} += $expected->{$old} // 0;
}
my %initial_source;
my %initial_target;
my %replacements_for_source = %replacements;
my %targets_for_source;
for my $old (keys %replacements_for_source) {
    $initial_source{$old} = 0;
    $targets_for_source{$replacements_for_source{$old}} //= 0;
    $targets_for_source{$replacements_for_source{$old}} += $expected->{$old} // 0;
}
for my $target (keys %targets_for_source) {
    $initial_target{$target} = 0;
}
find({
    no_chdir => 1,
    wanted => sub {
        return unless -f $_ && /\.svg\z/;
        my $path = $File::Find::name;
        open my $fh, '<:raw', $path or die "$path: $!\n";
        local $/;
        my $data = <$fh>;
        for my $old (keys %replacements_for_source) {
            my $count = () = $data =~ /\Q$old\E/g;
            $initial_source{$old} += $count;
        }
        for my $target (keys %initial_target) {
            my $count = () = $data =~ /\Q$target\E/g;
            $initial_target{$target} += $count;
        }
    },
}, $root);

my $fresh_source = 1;
my $already_patched = 1;
for my $old (keys %replacements_for_source) {
    my $count = $initial_source{$old} // 0;
    $fresh_source = 0 if $count != ($expected->{$old} // 0);
    $already_patched = 0 if $count != 0;
}
if (!$fresh_source && !$already_patched) {
    for my $old (sort keys %replacements_for_source) {
        my $count = $initial_source{$old} // 0;
        my $required = $expected->{$old} // 0;
        die "$root: expected either $required source $old SVG color(s) or an already-patched asset tree, found $count\n"
            if $count != $required;
    }
}
if ($already_patched) {
    for my $target (sort keys %targets_for_source) {
        my $actual = $initial_target{$target} // 0;
        my $required = $targets_for_source{$target};
        die "$root: expected $required already-patched $target SVG color(s), found $actual\n"
            unless $actual == $required;
    }
}

my %seen;
my %changed;
my %target_seen;

find({
    no_chdir => 1,
    wanted => sub {
        return unless -f $_ && /\.svg\z/;
        my $path = $File::Find::name;
        open my $fh, '+<:raw', $path or die "$path: $!\n";
        local $/;
        my $data = <$fh>;
        my $original = $data;

        for my $old (sort keys %replacements) {
            my $count = () = $data =~ /\Q$old\E/g;
            next unless $count;
            $seen{$old} += $count;
            my $new = $replacements{$old};
            $data =~ s/\Q$old\E/$new/g;
            $changed{$old} += $count;
        }
        for my $target (sort keys %target_expected) {
            my $count = () = $data =~ /\Q$target\E/g;
            $target_seen{$target} += $count;
        }
        return if $data eq $original;

        seek $fh, 0, 0 or die "$path: seek failed: $!\n";
        print {$fh} $data or die "$path: write failed: $!\n";
        truncate $fh, length($data) or die "$path: truncate failed: $!\n";
        close $fh or die "$path: close failed: $!\n";
        print "patched SVG colors: $path\n";
    },
}, $root);

for my $old (sort keys %replacements) {
    my $old_count = $seen{$old} // 0;
    my $target = $replacements{$old};
    my $expected_count = $expected->{$old} // 0;
    if ($old_count == $expected_count) {
        print "$old -> $target: $old_count occurrence(s)\n";
        next;
    }
    next if $old_count == 0;
    die "$root: expected $expected_count $old SVG color(s), found $old_count\n";
}

for my $target (sort keys %target_expected) {
    my $actual = $target_seen{$target} // 0;
    my $expected_count = $target_expected{$target};
    die "$root: expected $expected_count $target SVG color(s), found $actual\n"
        unless $actual == $expected_count;
    print "$target target: $actual occurrence(s)\n";
}
