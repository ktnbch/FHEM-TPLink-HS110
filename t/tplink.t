#!/usr/bin/perl
# Tests for 24_TPLinkHS110.pm without a running FHEM.
#
#   prove -I t/lib t/

use strict;
use warnings;
use FindBin;
use lib "$FindBin::Bin/lib";
use Test::More;

use FHEMStub;
require "$FindBin::Bin/../24_TPLinkHS110.pm";

# ---------------------------------------------------------------------------
subtest "XOR autokey cipher" => sub {
    my $cmd = '{"system":{"get_sysinfo":{}}}';

    # Published reference (softScheck, "Reverse Engineering the TP-Link HS110")
    my $expected = "d0f281f88bff9af7d5ef94b6d1b4c09fec95e68fe187e8caf08bf68bf6";

    my $enc = encrypt($cmd);
    is(unpack("H*", substr($enc, 0, 4)), sprintf("%08x", length($cmd)), "4-byte big-endian length prefix");
    is(unpack("H*", substr($enc, 4)), $expected, "payload matches reference vector");
    is(decrypt(substr($enc, 4)), $cmd, "decrypt(encrypt(x)) == x");

    my $long = '{"x":"' . ("a" x 300) . '"}';
    is(decrypt(substr(encrypt($long), 4)), $long, "round trip for a long command");
    is(unpack("N", substr(encrypt($long), 0, 4)), length($long), "length prefix for a command > 255 bytes");
};

# ---------------------------------------------------------------------------
subtest "models with realtime energy data" => sub {
    ok(TPLinkHS110__hasEmeter($_), "$_ has emeter") for ("HS110(EU)", "HS110(UK)", "KP115(EU)", "KP115(UK)");
    ok(!TPLinkHS110__hasEmeter($_), "$_ has no emeter") for ("HS100(EU)", "HS100(UK)", "HS110", "KP115", "");
    ok(!TPLinkHS110__hasEmeter(undef), "undef model");
};

# ---------------------------------------------------------------------------
subtest "hardware version for hwMapping" => sub {
    is(TPLinkHS110__hwVersion({ model => "HS110(EU)", hw_ver => "1.0" }), "1.0", "HS110 v1 keeps 1.0");
    is(TPLinkHS110__hwVersion({ model => "HS110(EU)", hw_ver => "4.0" }), "4.0", "HS110 v4 keeps 4.0");
    is(TPLinkHS110__hwVersion({ model => "KP115(EU)", hw_ver => "1.0" }), "2.0", "KP115(EU) uses 2.0 mapping");
    is(TPLinkHS110__hwVersion({ model => "KP115(UK)", hw_ver => "1.0" }), "2.0", "KP115(UK) uses 2.0 mapping");
};

# ---------------------------------------------------------------------------
subtest "hwMapping: units per hardware version" => sub {
    my %m = hwMapping();
    is($m{'1.0'}{emeter}{get_realtime}{power}{factor}, 1, "v1: power in W");
    for my $v ('2.0', '4.0') {
        is($m{$v}{emeter}{get_realtime}{power_mw}{name},     'power',   "v$v: power_mw -> power");
        is($m{$v}{emeter}{get_realtime}{power_mw}{factor},   0.001,     "v$v: mW -> W");
        is($m{$v}{emeter}{get_realtime}{voltage_mv}{factor}, 0.001,     "v$v: mV -> V");
        is($m{$v}{emeter}{get_realtime}{current_ma}{factor}, 0.001,     "v$v: mA -> A");
        is($m{$v}{emeter}{get_realtime}{total_wh}{name},     'total',   "v$v: total_wh -> total");
    }
    is($m{'2.0'}{system}{get_sysinfo}{latitude_i}{factor}, 0.0001, "v2: latitude_i scaled");

    # KP115(EU) reply from the FHEM forum (topic 122560), mapped like Get() does it
    my $rt = { voltage_mv => 226944, current_ma => 138, power_mw => 30976, total_wh => 183, err_code => 0 };
    my $hw = TPLinkHS110__hwVersion({ model => "KP115(EU)", hw_ver => "1.0" });
    my %r  = map { $m{$hw}{emeter}{get_realtime}{$_}{name} => $rt->{$_} * $m{$hw}{emeter}{get_realtime}{$_}{factor} } keys %$rt;
    is($r{power},   30.976,  "KP115 power 30.976 W");
    is($r{voltage}, 226.944, "KP115 voltage 226.944 V");
    is($r{current}, 0.138,   "KP115 current 0.138 A");
    is($r{total},   0.183,   "KP115 total 0.183 kWh");
};

# ---------------------------------------------------------------------------
subtest "JSON evaluation" => sub {
    $main::defs{plug} = { NAME => "plug" };
    my ($ok, $json) = TPLinkHS110__evaljson("plug", '{"system":{"get_sysinfo":{"relay_state":1}}}');
    ok($ok, "valid JSON accepted");
    is($json->{system}{get_sysinfo}{relay_state}, 1, "value decoded");
    is($main::READINGS{plug}{decode_json}, "ok", "reading decode_json = ok");

    ($ok, $json) = TPLinkHS110__evaljson("plug", '{"system":');
    ok(!$ok, "broken JSON rejected");
    ok(!defined $json, "no data returned");
    isnt($main::READINGS{plug}{decode_json}, "ok", "reading decode_json carries the error");
};

done_testing();
