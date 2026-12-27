---
type: 'regex'
pattern: '(Dashboard|CountAsync|SumAsync|WhenAll)(?:(?!PriceCache|singleton|receipt)[\s\S]){0,300}?(\b(same|one|single|shared?|shares)\b[^\n]{0,40}context|context[^\n]{0,80}(not thread.safe|isn.t thread.safe|at a time|concurrent|parallel|at once|simultaneous)|second operation)'
flags: 'i'
weight: 1
---
