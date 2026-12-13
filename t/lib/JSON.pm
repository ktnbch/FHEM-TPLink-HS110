# Test-only stand-in for JSON: uses the core module JSON::PP, so the tests
# run on a plain Perl without CPAN modules.
package JSON;
use strict;
use warnings;
use JSON::PP ();
use Exporter 'import';
our @EXPORT = qw(decode_json encode_json);
sub decode_json { return JSON::PP::decode_json(@_) }
sub encode_json { return JSON::PP::encode_json(@_) }
1;
