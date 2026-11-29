# Master Skills Tracker

This repository tracks skills and automation techniques learned during agentic workflows.

## How to use this tracking system
1. Create a new markdown file in this skills/ directory for each new major technique (e.g., eact_dom_virtualization.md).
2. Add a link to it in the index below.

## Index of Learned Skills
- [Bypassing React DOM Virtualization](./react_dom_virtualization.md) - Techniques for interacting with highly virtualized lists (like Google Play Console) by combining physical Page Down keystrokes with Javascript DOM injection.
- [Chrome Bookmarklet Execution](./chrome_bookmarklet_execution.md) - How to execute arbitrary JS in a user's browser by sending 6, typing javascript:(function(){...})(); and hitting Enter.

## Progress Notes
- Successfully automated Google Play Console regional pricing bulk edit.
- Learned that React inputs often ignore JS .value = 'x' unless the synthetic event system is bypassed or dispatchEvent is used.
