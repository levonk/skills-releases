# Stale PR and Upstream Restructuring Triage

Use this when a nixify PR has been open long enough that upstream moved,
renamed, split, or reimplemented the component being packaged. The correct
response is not always "rebase harder." A stale packaging PR can become the
wrong contribution even when every conflict is mechanically resolvable.

## Decision tree

1. **Map the upstream delta before touching the branch.** Compare the PR base
   with current upstream `main` and identify whether the project:
   - moved the component to a new repository or directory,
   - split a monolithic app into multiple packages,
   - replaced the release pipeline or artifact layout,
   - merged a competing/companion packaging change,
   - or simply advanced versioned files with no structural change.
2. **Rebase only when the contribution target is unchanged.** If the same
   component still lives in the same repo, the release assets have the same
   meaning, and no overlapping packaging PR landed, rebase the branch and
   refresh generated artifacts from scratch.
3. **Rescope when upstream restructured but the need remains.** Close or
   repurpose the stale PR and open a fresh, smaller PR against the new home or
   package boundary. Do not carry forward a large diff whose path names and
   assumptions describe the old architecture. Reference the old PR as prior
   art and state exactly what was rescued versus discarded.
4. **Close when upstream superseded the contribution.** If upstream merged its
   own flake, moved the component elsewhere, or changed distribution so the PR
   no longer solves a user problem, close with a short evidence-based comment.
   Keeping a technically mergeable but semantically obsolete PR open is noise.
5. **Coordinate when another PR overlaps.** Comment with the deduplication
   evidence and either review the other PR or divide scope explicitly. Do not
   race two packaging implementations.

## Required evidence in the close/rescope comment

- Current upstream location of the component (path/repo/commit).
- What changed structurally (release assets, build entry points, ownership).
- Whether the original packaging need still exists.
- The follow-up action: closed as superseded, resubmitted at a new location,
  or narrowed to a specific remaining gap.

## Practical rules

- Never resolve conflicts by deleting upstream's new structure just to make
  the old PR apply.
- Regenerate analysis artifacts after restructuring: rerun platform detection,
  release detection, multi-toolchain detection, native-input detection, and
  self-mutation detection. Do not reuse stale Step 4/5 outputs.
- Treat review comments on the stale PR as requirements only if they still
  apply to the new architecture.
- A fresh PR is often cleaner than a long rebase chain. Squashed, current
  evidence beats preserved branch archaeology.
