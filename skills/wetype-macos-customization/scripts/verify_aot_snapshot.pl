#!/usr/bin/perl
use strict;
use warnings;

my ($build, $arch, $path) = @ARGV;
die "usage: $0 657|684|689|697 arm64|x86_64 THIN_APP_FRAMEWORK_FILE\n"
    unless defined $path && defined $arch && ($arch eq 'arm64' || $arch eq 'x86_64');

my %records = (
    657 => {
        arm64 => [
            [0x4e336d, '11110fb9c0'], [0x4e3372, '6f5002b8'],
            [0x4e3385, '766202b8'], [0x4e329e, '0e2903b8'],
            [0x4e32e4, '66585ab8'], [0x4e338a, '706f23bf'],
        ],
        x86_64 => [
            [0x51d84f, '11110fb9c0'], [0x51d854, '6f5002b8'],
            [0x51d867, '766202b8'], [0x51d780, '0e2903b8'],
            [0x51d7c6, '66585ab8'], [0x51d86c, '706f23bf'],
        ],
    },
    684 => {
        arm64 => [
            [0x4eb60b, '11110fb9c0'], [0x4eb610, '6f5002b8'],
            [0x4eb61f, '766202b8'], [0x4eb538, '0e2903b8'],
            [0x4eb582, '66585ab8'], [0x4eb624, '706f23bf'],
        ],
        x86_64 => [
            [0x525af8, '11110fb9c0'], [0x525afd, '6f5002b8'],
            [0x525b0c, '766202b8'], [0x525a25, '0e2903b8'],
            [0x525a6f, '66585ab8'], [0x525b11, '706f23bf'],
        ],
    },
    689 => {
        arm64 => [
            [0x4eb007, '11110fb9c0'], [0x4eb00c, '6f5002b8'],
            [0x4eb01b, '766202b8'], [0x4eaf34, '0e2903b8'],
            [0x4eaf7e, '66585ab8'], [0x4eb020, '706f23bf'],
        ],
        x86_64 => [
            [0x525533, '11110fb9c0'], [0x525538, '6f5002b8'],
            [0x525547, '766202b8'], [0x525460, '0e2903b8'],
            [0x5254aa, '66585ab8'], [0x52554c, '706f23bf'],
        ],
    },
    697 => {
        arm64 => [
            [0x522b6d, '11110fb9c0'], [0x522b72, '6f5002b8'],
            [0x522b81, '766202b8'], [0x522a56, '0e2903b8'],
            [0x522aa0, '66585ab8'], [0x522b86, '706f23bf'],
        ],
        x86_64 => [
            [0x561032, '11110fb9c0'], [0x561037, '6f5002b8'],
            [0x561046, '766202b8'], [0x560f1b, '0e2903b8'],
            [0x560f65, '66585ab8'], [0x56104b, '706f23bf'],
        ],
    },
);

die "unsupported AOT snapshot profile: $build $arch\n"
    unless defined $build && ref($records{$build}) eq 'HASH'
        && ref($records{$build}{$arch}) eq 'ARRAY';

open my $fh, '<:raw', $path or die "$path: $!\n";
for my $record (@{ $records{$build}{$arch} }) {
    my ($offset, $expected_hex) = @$record;
    my $expected = pack('H*', $expected_hex);
    seek($fh, $offset, 0) or die "$path: seek failed at " . sprintf("0x%x\n", $offset);
    my $actual = '';
    my $read = read($fh, $actual, length($expected));
    die "$path: short read at " . sprintf("0x%x\n", $offset)
        unless defined $read && $read == length($expected);
    die sprintf("%s: refusing modified Dart AOT snapshot at 0x%x (%s, expected %s)\n",
        $path, $offset, unpack('H*', $actual), $expected_hex)
        unless $actual eq $expected;
}
close $fh or die "$path: close failed: $!\n";
print "Dart AOT snapshot source bytes preserved for WeType $build ($arch)\n";
