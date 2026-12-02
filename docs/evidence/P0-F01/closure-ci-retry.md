# P0-F01 Closure CI Retry

The first closure run exposed stale regression fixtures and was replaced with a corrected atomic closure commit. The immediate force-with-lease replacement caused GitHub's next push event to reference the replaced commit as `before`; that orphaned SHA was not fetched by checkout, so range validation could not resolve its base.

This evidence-only commit is intentionally based on the current reachable closure head. It changes no product scope, feature state, acceptance criterion, validator, test, engine setting, or gameplay file. Its sole purpose is to run the unchanged governance suite with a reachable base and confirm the final closure tree.
