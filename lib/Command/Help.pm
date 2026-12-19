package Command::Help;
use feature 'say';

use Moo;
use strictures 2;

use namespace::clean;

use Exporter qw(import);
our @EXPORT_OK = qw(cmd_help);

has bot                 => ( is => 'ro' );
has discord             => ( is => 'lazy', builder => sub { shift->bot->discord } );
has log                 => ( is => 'lazy', builder => sub { shift->bot->log } );

has name                => ( is => 'ro', default => 'Help' );
has access              => ( is => 'ro', default => 0 ); # 0 = Public, 1 = Bot-Owner Only, 2 = Server-Owner Only
has description         => ( is => 'ro', default => 'List all commands currently available to the bot, or detailed information about a specific command' );
has pattern             => ( is => 'ro', default => '^help ?' );
has function            => ( is => 'ro', default => sub { \&cmd_help } );
has usage               => ( is => 'ro', default => <<EOF
Basic Usage: `!help`

Advanced Usage: `!help <Command>`
Eg: `!help uptime`
EOF
);

sub cmd_help
{
    my ($self, $msg) = @_;

    my $channel = $msg->{'channel_id'};
    my $author  = $msg->{'author'};

    my $args    = $msg->{'content'};

    my $pattern = $self->pattern;
    $args =~ s/$pattern//i;

    my $replyto = '<@' . $author->{'id'} . '>';

    my $commands = $self->bot->get_commands;
    my $trigger  = $self->bot->trigger;

    if ( defined $args and length $args > 0 )
    {
        my $command = undef;
        foreach my $pattern (%{$self->bot->patterns})
        {
            if ( $args =~ /$pattern/i ) 
            {
                $command = $self->bot->get_command_by_pattern($pattern);
                last;
            }
        }

        if ( defined $command )
        {
            my $help_str = "__**" . $command->{'name'} . "**__: \n\n`" . $command->{'description'} . "`\n\n";
            $help_str .= "__**Usage:**__\n\n" . $command->{'usage'};
            my $info_str = $command->{'info'} if defined $command->{'info'};

            # Reply via DM, ack the message with a checkmark reaction
            $self->discord->send_ack_dm($channel, $msg->{'id'}, $author->{'id'}, $help_str, sub {
                # Commands may also implement additional info / FAQ, which we can send as a separate message.
                $self->discord->send_dm($author->{'id'}, "__**Info / FAQ:**__\n\n" . $info_str) if $info_str;
            });
        }
        else
        {
            $self->discord->send_message($channel, "Sorry, no command exists by that name.");
        }
    }
    else    # Display all
    {
        my (@public, @botowner, @serverowner);
        foreach my $key (sort keys %{$commands})
        {
            my $command = $self->bot->get_command_by_name($key);
            my $access  = $command->{'access'};
            if ( defined $access )
            {
                push @public, $key      if $access == 0;
                push @botowner, $key    if $access == 1;
                push @serverowner, $key if $access == 2;
            }
        }

        my $help_str = "This bot has the following commands available: \n\n";
        if (@public) 
        {
            $help_str .= "**Public:**```\n";
            $help_str .= "- $_\n" foreach (@public);
        }
        if (@botowner) 
        {
            $help_str .= "```\n\n**Restricted to Bot Owner:**```\n";
            $help_str .= "- $_\n" foreach (@botowner);
        }
        if (@serverowner) 
        {
            $help_str .= "```\n\n**Restricted to Server Owner:**```\n";
            $help_str .= "- $_\n" foreach (@serverowner);
        }
        $help_str .= "```\n\nUse `" . $trigger . "help <command>` to see more about a specific command.";

        my $client_id = $self->bot->client_id();
    
        # Send a message back to the user via DM
        $self->discord->send_ack_dm($channel, $msg->{'id'}, $author->{'id'}, $help_str);
    }
}

1;