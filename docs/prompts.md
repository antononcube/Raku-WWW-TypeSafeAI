
## WWW::TypeSafeAI interface

Following the conventions of my Raku "WWW::OpenAI" package, provide both a general-purpose function and specialized convenience functions for the package "WWW::TypeSafeAI" in this directory.

I have provided in this directory the general structure of the "WWW::TypeSafeAI" package following "WWW::XAI" -- feel free to make any corrections in order to have functionalities consistent with the TypeSafe-AI's documentation given at https://docs.typesafe.ai/concepts/system-one .

I am especially interested in supporting the Advanced Struture exemplified here : https://docs.typesafe.ai/primitives/advanced .

### Functions

| Function              | Purpose                                  |
| --------------------- | ---------------------------------------- |
| `typesafe-system-one` | General System One request               |
| `typesafe-noul`       | Binary probabilistic judgment            |
| `typesafe-choice`     | Selection among alternatives             |
| `typesafe-score`      | Ordinal evaluation                       |
| `typesafe-box`        | Image bounding-box estimation            |
| `typesafe-models`     | Model discovery, if supported by the API |

### General-purpose usage

```raku
use WWW::TypeSafeAI;

my %questions =
    language => {
        type => 'choice',
        instructions => 'What programming language is used?',
        criteria => {
            Raku   => Nil,
            Python => Nil,
            R      => Nil
        }
    },
    functional => {
        type => 'noul',
        instructions => 'Does the code use functional programming?'
    };

typesafe-system-one(
    state => 'my @res = @data.map(*²).grep(* > 10);',
    questions => %questions,
    model => 'jev-latest'
);
```

### Convenience function usage

```raku
typesafe-choice(
    'Extract 20 topics from the document collection.',
    'Which computational workflow is requested?',
    <Classification LatentSemanticAnalysis Regression>
);
```

### Question constructors

I would also provide composable question constructors that do not themselves make API calls.

```raku
my %questions =
    workflow => choice-question(
        'Which computational workflow is requested?',
        <Classification LatentSemanticAnalysis Regression>
    ),
    dataset-specified => noul-question(
        'Is a dataset explicitly specified?'
    ),
    specificity => score-question(
        'How specific is the computation specification?',
        [
            'Vague request',
            'Partially specified computation',
            'Fully specified computation'
        ]
    );

typesafe-system-one(:$state, :%questions);
```

This separation between question construction and execution is particularly important because of System One's parallel question evaluation capabilities.

It also facilitates programmatic question generation from your existing template specifications.

### Preserve structured instructions

One important design decision: the Raku interface should not restrict instructions to `Str`.

It should accept native Raku structures:

```raku
choice-question(
    {
        question => 'Which paradigm is used?',
        focus => [
            'Function composition',
            'Immutability',
            'Higher-order functions'
        ]
    },
    %criteria
);
```

Similarly, structured criteria should be passed through without flattening them into strings.

This would allow Raku's hashes, arrays, and nested data structures to be used directly as representations of semantic specifications.
