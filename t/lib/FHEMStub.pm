# Minimal stand-in for the parts of fhem.pl that 24_TPLinkHS110.pm needs,
# so the module can be loaded by the test suite without FHEM.
package main;
use strict;
use warnings;

use vars qw(%defs %attr %modules $readingFnAttributes %READINGS);
$readingFnAttributes = "";
%READINGS = ();

sub Log3                { return }
sub AttrVal             { my ($d, $n, $default) = @_; return $attr{$d}{$n} // $default }
sub InternalTimer       { return }
sub RemoveInternalTimer { return }
sub readingsBeginUpdate { return }
sub readingsEndUpdate   { return }
sub readingsBulkUpdate  { my ($hash, $r, $v) = @_; $READINGS{$hash->{NAME} // ''}{$r} = $v; return }
sub readingsSingleUpdate { my ($hash, $r, $v) = @_; $READINGS{$hash->{NAME} // ''}{$r} = $v; return }

1;
