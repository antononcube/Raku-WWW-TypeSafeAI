unit module WWW::TypeSafeAI::Request;

use JSON::Fast;
use HTTP::Tiny;

sub typesafe-request(
    Str:D :$url!,
    Associative :$body,
    :%headers,
    :api-key(:$auth-key) = Whatever,
    UInt:D :$timeout = 10,
    :$format = 'hash',
    Str:D :$method = 'tiny',
    Bool:D :$echo = False
) is export {
    my $loopback = $url ~~ /
        ^ :i 'http' 's'? '://' [ 'localhost' | '127.0.0.1' | '[::1]' ] [ ':' <[0..9]>+ ]? '/'
    /;
    my %request-headers = %headers;
    unless $loopback && $auth-key ~~ Whatever {
        my $key = $auth-key ~~ Whatever
            ?? (%*ENV<TYPESAFE_API_KEY> || %*ENV<TYPESAFEAI_API_KEY>)
            !! $auth-key;
        return fail 'Provide auth-key or set TYPESAFE_API_KEY.'
            unless $key ~~ Str:D && $key.chars;
        %request-headers<Authorization> = "Bearer $key";
    }

    die "The argument method is expected to be 'tiny'."
    unless $method.lc eq 'tiny';

    my $client = HTTP::Tiny.new(max-redirect => 0);
    my &send = {
        if $body.defined {
            %request-headers<Content-Type> = 'application/json';
            $client.post($url, headers => %request-headers, content => to-json($body))
        } else {
            $client.get($url, headers => %request-headers)
        }
    };

    # HTTP::Tiny uses blocking I/O. Limit the wait for its response.
    my $request = start { send() };
    if $timeout {
        await Promise.anyof($request, Promise.in($timeout));
        return fail "TypeSafe API request timed out after $timeout seconds."
            if $request.status ~~ Planned;
    }
    my %response = await $request;
    my $status = %response<status>;
    my $content = %response<content> // '';
    my $text = $content ~~ Blob ?? $content.decode !! $content.Str;

    unless 200 <= $status < 300 {
        my $error = try { from-json($text) };
        my $detail = $error ~~ Associative ?? $error<detail> !! Nil;
        my $message = ($detail ~~ Str ?? $detail !! to-json($detail, :!pretty)) if $detail.defined;
        return fail "TypeSafe API request failed (HTTP $status): " ~
            ($message // ($text || %response<reason> || 'No response body'));
    }

    note $text if $echo;
    return $text if $format ~~ Whatever || $format.lc eq any(<asis as-is as_is json>);

    my $decoded = from-json($text);
    return $decoded unless $format.lc eq 'values';

    if $decoded<answers>:exists {
        return $decoded<answers>.pairs.map(-> $answer {
            $answer.key => $answer.value{$answer.value<type>}
        }).Hash;
    }

    return $decoded<models>.map(*<name>).Array
}
