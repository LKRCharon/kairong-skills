#!/usr/bin/env perl
use strict;
use warnings;
use FindBin;
use lib "$FindBin::Bin/lib";
use WetypeTheme qw(load_theme);

my ($name, $field) = @ARGV;
die "usage: theme_query.pl THEME FIELD\n" unless $name && $field;
my $theme = load_theme($name);
my $value = $theme->{$field};
die "unknown or non-scalar theme field: $field\n" unless defined $value && !ref($value);
print "$value\n";
