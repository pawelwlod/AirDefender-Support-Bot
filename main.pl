#!/usr/bin/env perl

use v5.10;
use strict;
use warnings;

binmode STDOUT, ":utf8";

use FindBin 1.51 qw( $RealBin );
use lib "$RealBin/lib";

use Config::Tiny;
use Bot::AirDefenderSupport;
# use Command::Help; (TEMPLATE)
use Command::Template;
use Command::Uptime;
use Command::Help;

my $config_file = $ARGV[0] // 'config.ini';
my $config      = Config::Tiny->read($config_file, 'utf8');
say localtime(time) . " Loaded Config: $config_file";

my $bot = Bot::AirDefenderSupport->new(
    config => $config,
);

# $bot->add_command( Command::Help->new('bot' => $bot) ); (TEMPLATE)
$bot->add_command( Command::Template->new(bot => $bot) );
$bot->add_command( Command::Uptime->new(bot => $bot) );
$bot->add_command( Command::Help->new(bot => $bot) );

$bot->start();
