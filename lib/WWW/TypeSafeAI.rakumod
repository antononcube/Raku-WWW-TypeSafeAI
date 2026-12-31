unit module WWW::TypeSafeAI;

use WWW::TypeSafeAI::Request;

our sub typesafe-base-url() is export {
    'https://api.typesafe.ai/v1'
}

sub noul-question($instructions, $criteria = Nil --> Hash) is export {
    my %question = type => 'noul', :$instructions;
    %question<criteria> = $criteria if $criteria.defined;
    %question
}

proto sub choice-question(|) is export {*}

multi sub choice-question($instructions, Associative:D $criteria --> Hash) {
    %(type => 'choice', :$instructions, :$criteria)
}

multi sub choice-question($instructions, Positional:D $options --> Hash) {
    choice-question($instructions, $options.map({ $_ => Nil }).Hash)
}

sub score-question($instructions, Positional:D $criteria --> Hash) is export {
    %(type => 'score', :$instructions, :$criteria)
}

sub box-question($instructions --> Hash) is export {
    %(type => 'box', :$instructions)
}

proto sub typesafe-system-one(|) is export {*}

multi sub typesafe-system-one(:$state!, *%options) {
    if (%options<questions>:!exists) && $state ~~ Associative:D
        && ($state<state>:exists) && ($state<questions>:exists) {
        my %body-options = $state.pairs.grep({ .key eq any(<questions model assets>) });
        return typesafe-system-one($state<state>, |%(|%body-options, |%options));
    }

    typesafe-system-one($state, |%options)
}

multi sub typesafe-system-one(
    $state where { $_ ~~ Str:D | Associative:D | Positional:D },
    Associative:D :$questions!,
    Str:D :$model = 'jev-latest',
    Associative :$assets,
    Bool:D :$long-context = False,
    Str:D :$base-url = typesafe-base-url(),
    *%options
) {
    my %body = :$state, :$questions, :$model;
    %body<assets> = $assets if $assets.defined;

    my %headers;
    if $assets || $questions.values.first({ $_<type> eq 'box' }).defined {
        %headers<TypeSafe-Danger-Zone-Images> = 'true';
    }
    %headers<TypeSafe-Danger-Zone-Long-Context> = 'true' if $long-context;

    my $endpoint = $base-url.chomp('/');
    $endpoint ~= '/v1' if $endpoint ~~ /^ :i 'http' 's'? '://' <-[/\?\#]>+ $/;

    typesafe-request(url => "$endpoint/systemone", :%body, :%headers, |%options)
}

sub single-answer($state, %question, :$format = 'values', *%options) {
    my $response = typesafe-system-one($state, questions => %(answer => %question), :$format, |%options);
    return $response if $response ~~ Failure;
    $format ~~ Str:D && $format.lc eq 'values' ?? $response<answer> !! $response
}

sub typesafe-noul($state, $instructions, $criteria = Nil, *%options) is export {
    single-answer($state, noul-question($instructions, $criteria), |%options)
}

sub typesafe-choice($state, $instructions, $criteria, *%options) is export {
    single-answer($state, choice-question($instructions, $criteria), |%options)
}

sub typesafe-score($state, $instructions, $criteria, *%options) is export {
    single-answer($state, score-question($instructions, $criteria), |%options)
}

sub typesafe-box($state, $instructions, *%options) is export {
    single-answer($state, box-question($instructions), |%options)
}

sub typesafe-models(
    Str:D :$base-url = typesafe-base-url(),
    :$format = 'values',
    *%options
) is export {
    typesafe-request(url => $base-url.chomp('/') ~ '/models', :$format, |%options)
}
