# WWW::TypeSafeAI

A Raku client for the [TypeSafe System One API](https://docs.typesafe.ai/concepts/system-one).

Install from a checkout with `zef install .`. Set `TYPESAFE_API_KEY` or pass `:auth-key` (`:api-key` is an alias). The client also recognizes `TYPESAFEAI_API_KEY`.

## Ask several questions in one request

Pass a string, hash, or array as the state, and a hash of named questions. The response uses the same names in `answers`. You can supply question hashes directly or build them with `choice-question`, `noul-question`, `score-question`, and `box-question`. The constructors can be called without credentials.

```raku
use WWW::TypeSafeAI;

my $base-url = 'http://127.0.0.1:11434';
my $model = 'nemotron-3.5-decision:latest';

my $state = { code => 'my @res = @data.map(*²).grep(* > 10);' };

my %questions =
    language => choice-question(
        {
            question => 'Which language is used?',
            focus => ['Collection operations', 'Anonymous functions']
        },
        {
            Raku   => { clues => ['WhateverCode', 'sigils'] },
            Python => { clues => ['Comprehensions', 'lambda'] },
            R      => Nil
        }
    ),
    functional => noul-question(
        'Does the code use functional programming?',
        { true => { look-for => ['Function composition', 'Higher-order functions'] } }
    ),
    specificity => score-question(
        'How specific is the computation?',
        [
            'Vague request',
            { description => 'Partial specification', missing => ['Inputs or operations'] },
            'Fully specified computation'
        ]
    );

my $response = typesafe-system-one(:$state, :%questions, :$model, :$base-url);
say $response<answers><language>;
```
```
# {choice => Raku, confidence => 0.9974938751896654, probabilities => {Python => 0.0009392563177713513, R => 0.0007314935557850927, Raku => 0.9983292501264437}, type => choice}
```

Instructions and criterion descriptions can contain nested hashes and arrays. `Nil` serializes as JSON `null`. A Choice list such as `<Raku Python R>` creates a map with a null description for each option. Score criteria stay in the order supplied, from the lowest to the highest level. [Advanced structure](https://docs.typesafe.ai/primitives/advanced)

## Ask one question

| Function | Arguments | Default result |
| --- | --- | --- |
| `typesafe-noul` | State, instructions, optional criteria hash | Probability of yes |
| `typesafe-choice` | State, instructions, criteria hash or list of names | Selected name |
| `typesafe-score` | State, instructions, ordered criteria list | Numeric score |
| `typesafe-box` | State, instructions, named `:assets` | Hash of normalized edges |

```raku
typesafe-choice(
    'Extract 20 topics from the document collection.',
    'Which computational workflow is requested?',
    <Classification LatentSemanticAnalysis Regression>,
    :$model, :$base-url
);
```
```
# LatentSemanticAnalysis
```

For images, pass a map of base64 assets and reference its keys in the state or question. The client enables TypeSafe's image header for assets and Box questions. [TypeSafe images](https://docs.typesafe.ai/images)

```raku, eval=FALSE
my Str $png-base64 = 'photo.base64'.IO.slurp.trim;
my %assets = 'image-ref-1' => { format => 'png', data_base64 => $png-base64 };

my $edges = typesafe-box(
    { photo => 'image-ref-1' },
    'Find the coffee mug in `photo`.',
    :%assets
);
```

## Responses and model discovery

`typesafe-system-one` defaults to `format => 'hash'` and returns the full response, including model, usage, and typed answers. Use `format => 'values'` for a hash of question names to their primary values. The convenience functions default to a single value. Pass `format => 'hash'` to a convenience function to read the full response and the typed answer at `<answers><answer>`. Use `format => 'json'` or `format => 'as-is'` for the response body as text.

`typesafe-models()` returns an array of model names available to the authenticated account. Pass `format => 'hash'` for model metadata. [List models](https://docs.typesafe.ai/api/list-models)

The HTTP options include `:base-url`, `:auth-key`, and `:timeout`. For System One, a base URL with no path gets the `/v1` prefix automatically. The timeout is a response wait limit in seconds and defaults to 10. A value of 0 waits for the HTTP client directly. Pass `:long-context` to System One or a convenience function to enable the API's long-context header.

## Local Ollama

With Ollama 0.35 or later running and `tev1:latest` installed, pass its URL as `:base-url`. Loopback requests use an API key only when you pass one explicitly. [Ollama decision models](https://ollama.com/blog/ollama-now-supports-jev-style-decision-models)

```raku
my %request =
    state => 'Could I exchange these shoes?',
    model => 'tev1:latest',
    questions => { exchange => noul-question('Does the customer ask for an exchange?') };

my $response = typesafe-system-one(state => %request, model => 'nemotron-3.5-decision:latest', base-url => 'http://127.0.0.1:11434');
say $response<answers><exchange>;
```
```
# {noul => 0.9991169541522155, type => noul}
```

The `state` argument can carry a complete request hash when you omit the separate `questions` argument. An explicit `:model` overrides the model in that hash.

## Command line

```shell
typesafe-system-one --help
```
```
# Usage:
#   typesafe-system-one [<words> ...] [--questions=<Str>] [--state-json=<Str>] [--assets=<Str>] [--path=<Str>] [-m|--model=<Str>] [-a|--auth-key=<Str>] [--base-url=<Str>] [--timeout[=UInt]] [-f|--format=<Str>] [--method=<Str>] [--long-context] -- Evaluate named System One questions about a state, or list models.
# Enable the long-context header.
#   
#     [<words> ...]          State as plain text.
#     --questions=<Str>      JSON object of named questions.
#     --state-json=<Str>     State as JSON.
#     --assets=<Str>         JSON object of base64 image assets.
#     --path=<Str>           Endpoint, systemone or models. [default: 'systemone']
#     -m|--model=<Str>       Model name or alias. [default: 'jev-latest']
#     -a|--auth-key=<Str>    API key. Defaults to TYPESAFE_API_KEY.
#     --base-url=<Str>       API base URL including the version. [default: 'https://api.typesaf…']
#     --timeout[=UInt]       Response wait limit in seconds. [default: 10]
#     -f|--format=<Str>      Output format, json, hash, or values. [default: 'json']
#     --method=<Str>         HTTP client. [default: 'tiny']
```

```shell
typesafe-system-one 'my @res = @data.map(*²);' \
  --questions='{"language":{"type":"choice","instructions":"Which language?","criteria":{"Raku":null,"Python":null}}}' \
  --base-url=http://127.0.0.1:11434 \
  --model=nemotron-3.5-decision:latest 
```
```
# {"model":"nemotron-3.5-decision:latest","answers":{"language":{"type":"choice","choice":"Raku","probabilities":{"Raku":0.998451238905712,"Python":0.00154876109428798},"confidence":0.9969024778114239}},"usage":{"input_tokens":122,"output_tokens":0},"prompt_eval_cached_count":0}
```

Use `--state-json` for structured state and `--assets` for a JSON object of base64 assets.
