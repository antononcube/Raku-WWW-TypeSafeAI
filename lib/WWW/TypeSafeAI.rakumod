unit module WWW::TypeSafeAI;

use JSON::Fast;
use Image::Markup::Utilities;
use WWW::TypeSafeAI::Request;

#==========================================================
# Utilities
#==========================================================
our sub typesafe-base-url() is export {
    return 'https://api.typesafe.ai/v1';
}

sub process_input($text, $role) {
    return $text unless $role ~~ Str:D;
    [{ :$role, content => $text.Str },];
}

sub is-message($message --> Bool) {
    if $message ~~ Map {
        return False unless $message<role>:exists;
        return $message<content>:exists;
    }
    if $message ~~ Pair {
        return False unless $message.key ~~ Str:D;
        return $message.value.defined;
    }
    False;
}

sub process_messages(@messages) {
    return Nil unless @messages.elems;

    my $all-messages = [&&] @messages.map(*.&is-message);
    return Nil unless $all-messages;

    @messages.map({
        if $_ ~~ Map {
            $_
        } else {
            %(role => $_.key.Str, content => $_.value.Str)
        }
    }).Array;
}


#==========================================================
# Models
#==========================================================
sub typesafe-models(
        :api-key(:$auth-key) = Whatever,
        Str:D :$method = 'tiny',
        :$format = 'values',
        UInt:D :$timeout = 10,
        Bool:D :$echo = False) is export {
    typesafe-console('', path => 'models', :$auth-key, :$method, :$timeout, :$format, :$echo)
}


#==========================================================
# XAI console
#==========================================================

#| Access the TypeSafeAI APIs.
our proto typesafe-console($text = '', Str:D :$path = 'chat', *%args) is export {*}

multi sub typesafe-console(*%args) {
    typesafe-console('', |%args);
}

multi sub typesafe-console(@texts, *%args) {
    my $messages = process_messages(@texts);
    return typesafe-console('', input => $messages, |%args) if $messages.defined;
    @texts.map({ typesafe-console($_, |%args) }).Array;
}

multi sub typesafe-system-one(Str:D $text,
                      Str:D :$path = 'chat',
                      :api-key(:$auth-key) = Whatever,
                      UInt:D :$timeout = 10,
                      :$format = Whatever,
                      Str:D :$method = 'tiny',
                      :$model is copy = Whatever,
                      :$base-url = typesafe-base-url(),
                      *%args) {
    my $echo = %args<echo> // False;
    my $url = $base-url;
    my %body;

   # ...
}
