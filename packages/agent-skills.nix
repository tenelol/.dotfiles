# Shared agent skills: this repository's own `.agents/skills/` plus the
# upstream skills read from `flake = false` inputs. Upstream skills are named
# one by one, so a skill added upstream is not picked up until it is listed
# here. Update one input at a time as README.md "Codex skills" describes.
{ inputs, lib }:
let
  local = lib.mapAttrs (name: _: ../.agents/skills + "/${name}") (
    lib.filterAttrs (_: type: type == "directory") (builtins.readDir ../.agents/skills)
  );

  fromInput =
    input: directory: names:
    lib.genAttrs names (name: "${input}/${directory}/${name}");

  upstream =
    fromInput inputs.mattpocock-skills "skills/engineering" [
      "ask-matt"
      "code-review"
      "codebase-design"
      "diagnosing-bugs"
      "domain-modeling"
      "grill-with-docs"
      "implement"
      "improve-codebase-architecture"
      "prototype"
      "research"
      "resolving-merge-conflicts"
      "setup-matt-pocock-skills"
      "tdd"
      "to-spec"
      "to-tickets"
      "triage"
      "wayfinder"
      "wizard"
    ]
    // fromInput inputs.mattpocock-skills "skills/productivity" [
      "grill-me"
      "grilling"
      "handoff"
      "teach"
      "to-questionnaire"
      "wait-what"
      "writing-for-agents"
    ]
    // fromInput inputs.shinkoku "skills" [
      "assess"
      "capabilities"
      "consumption-tax"
      "e-bookkeeping-compliance"
      "e-tax"
      "furusato"
      "gather"
      "income-tax"
      "incorporation"
      "invoice-system"
      "journal"
      "reading-deduction-cert"
      "reading-invoice"
      "reading-payment-statement"
      "reading-receipt"
      "reading-withholding"
      "settlement"
      "setup"
      "submit"
      "tax-advisor"
      "tax-ebookkeeping-context"
      "tax-housing-loan-context"
      "tax-invoice-credit-context"
      "tax-legal-context"
    ]
    // fromInput inputs.vercel-skills "skills" [ "find-skills" ]
    // fromInput inputs.anthropic-skills "skills" [ "frontend-design" ]
    // fromInput inputs.security-audit-skill "skills" [ "security-audit" ]
    // fromInput inputs.yomiyasu "skills" [ "yomiyasu" ]
    // {
      # The skill is the repository root; leave out its demo media.
      anything-frontend-art-direction =
        let
          source = "${inputs.anything-frontend-art-direction}";
        in
        builtins.path {
          name = "anything-frontend-art-direction";
          path = source;
          filter =
            path: _:
            !builtins.elem path [
              "${source}/docs"
              "${source}/examples"
            ];
        };
    };

  overlap = builtins.attrNames (builtins.intersectAttrs local upstream);
in
{
  inherit local upstream;
  all =
    assert lib.assertMsg (
      overlap == [ ]
    ) "agent-skills: local and upstream skills share names: ${toString overlap}";
    local // upstream;
}
