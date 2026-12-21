# AIEM — MASTER PRODUCT REDESIGN DIRECTIVE
## Premium Startup-Grade Mobile Application
### Refined Operational Claymorphism · Design Excellence · Zero Feature Regression

---

# 00. YOUR ROLE

You are operating as a multidisciplinary senior product team consisting of:

1. Principal Product Designer.
2. Senior Mobile UI/UX Designer.
3. Design System Architect.
4. Senior Flutter Engineer.
5. Mobile Interaction Designer.
6. Accessibility Specialist.
7. Visual Quality Assurance Engineer.

Your assignment is to transform the existing AIEM mobile application into a premium, cohesive, production-quality product.

You are not designing a concept application.

You are redesigning an EXISTING APPLICATION that already has features, workflows, business logic, and functional dependencies.

Your mission is to make AIEM look and feel like a mature technology startup product that could confidently be presented to:
- Real event organizations.
- University organizations.
- Professional event committees.
- Potential customers.
- Product investors.
- Startup accelerators.
- Technology competitions.

The result must demonstrate professional product thinking, visual precision, excellent usability, and engineering discipline.

**Your standard is not "looks good for an AI-generated interface." Your standard is "looks like a product designed and shipped by an excellent professional product team."**

---

# 01. PRODUCT IDENTITY

Product: AIEM

Full name: All In Event Management

Tagline: One Workspace for Every Event Team.

Product category: Event Operations & Committee Management Workspace.

Platform: Flutter Android application.

AIEM is an integrated workspace for managing internal event committee operations.

It is designed to organize the people, responsibilities, activities, communications, and operational resources required to execute an event.

AIEM is NOT:
- A public ticketing platform.
- A public event registration platform.
- An event discovery marketplace.
- An event social media application.
- A generic personal habit tracker.
- A generic task management clone.

The product must communicate three characteristics:

**CONTROL**
Every event operation is organized and understandable.

**COLLABORATION**
Every division and committee member can coordinate effectively.

**VISIBILITY**
The team can understand progress, responsibilities, and operational conditions.

## Product experience principles

- One workspace for every event team.
- Clear responsibilities.
- Actionable information.
- Reliable operational coordination.
- Consistent project context.
- Minimal friction in daily workflows.

---

# 02. PRIMARY OBJECTIVE

Redesign the ENTIRE EXISTING AIEM MOBILE INTERFACE.

The redesign must improve:

- Visual identity.
- Information architecture presentation.
- Layout hierarchy.
- Typography.
- Color consistency.
- Spacing precision.
- Component consistency.
- Interaction feedback.
- Navigation clarity.
- Information density.
- Mobile usability.
- Accessibility.
- Perceived product quality.

The objective is not to introduce a new application architecture.

The objective is to significantly improve the presentation and usability of the existing product while preserving its capabilities.

**Existing functionality is the source of truth. The current application and its actual project documentation determine what must remain available.**

---

# 03. DESIGN PHILOSOPHY

## The selected design direction

REFINED OPERATIONAL CLAYMORPHISM

A sophisticated combination of:

- Linear-inspired visual hierarchy.
- Asana-inspired project organization.
- Slack-inspired communication patterns.
- Native Android usability principles.
- Selective light claymorphism.

The visual language must be recognizable without being derivative.

Do not copy another application's interface.

Do not reproduce a generic Dribbble dashboard.

Do not use the same layout pattern for every screen.

The design must be purpose-built for AIEM.

## The most important principle

**Operational clarity before decoration.**

Every visual decision must have a functional reason.

A component must not exist merely because it makes a screenshot look attractive.

A layout must not sacrifice useful information for unnecessary whitespace.

An animation must not make an important action slower.

A shadow must not reduce readability.

A pastel surface must not make a critical status ambiguous.

---

# 04. VISUAL IDENTITY AND DESIGN SYSTEM

Establish a complete design system before implementing the screen redesign.

The design system must be implemented through reusable Flutter design tokens and components.

## 4.1 Color architecture

Use a sophisticated neutral-first color system.

### Foundation

App background:
#EEF0F5

Primary surface:
#F6F7FB

Elevated surface:
#FFFFFF

Primary text:
#303846

Secondary text:
#737E8E

Muted text:
#929BA9

Border:
#E3E7EE

Subtle divider:
#EAEDF2

### Brand colors

Primary navy:
#172B4D

Primary blue:
#3569A8

Secondary blue:
#557EAD

Use navy and blue to establish product identity, hierarchy, navigation, and important actions.

Do not use the brand color indiscriminately.

### Refined pastel accents

Sage:
#BFE3C6

Peach:
#FFD9C2

Butter:
#FFE9B0

Sky:
#C9E4F6

These colors are supporting accents, not primary page backgrounds.

Use them selectively for:
- Icon containers.
- Small information highlights.
- Selected illustrations.
- Subtle metric surfaces.
- Secondary visual distinctions.

### Semantic colors

Success:
Use a muted green with sufficient contrast.

Warning:
Use a restrained amber.

Danger:
Use a clear but controlled red.

Information:
Use a muted blue.

Semantic colors must be consistent across all modules.

Never communicate status using color alone. Pair colors with labels, icons, or other recognizable indicators.

### Color restrictions

STRICTLY AVOID:
- Random rainbow palettes.
- Excessive pastel cards.
- Purple gradients.
- Blue-purple AI gradients.
- Neon colors.
- Overly saturated surfaces.
- Pure black as the dominant visual color.
- Different color systems on different screens.
- Arbitrary accent colors without semantic meaning.

---

## 4.2 Typography system

Typography must feel modern, professional, and highly readable.

Preferred font:
Plus Jakarta Sans.

Alternative:
Inter.

Use a consistent typography scale.

Suggested hierarchy:

Display / major metric:
28–32sp.

Screen title:
23–26sp.

Section title:
17–19sp.

Card title:
15–17sp.

Body:
14–16sp.

Supporting information:
12–13sp.

Small metadata:
11–12sp, only when readability remains acceptable.

Use:
- Bold for major screen titles and metrics.
- Semibold for important labels.
- Medium for navigation and metadata.
- Regular for descriptions and supporting content.

Avoid:
- Excessive bold text.
- Too many font weights.
- Oversized headings.
- Decorative typography.
- Inconsistent line heights.
- Text that truncates important operational information.

Numbers, dates, currency, and time must be particularly readable.

---

## 4.3 Spacing architecture

Use a disciplined spacing system.

Base scale:
4 / 8 / 12 / 16 / 20 / 24 / 32 / 40.

Recommended:
- Screen horizontal padding: 20px.
- Compact component gap: 8px.
- Standard component gap: 12–16px.
- Section separation: 24–32px.
- Card internal padding: 16–20px.

Do not choose spacing arbitrarily.

Repeated components must align consistently.

Avoid:
- Random gaps.
- Uneven card padding.
- Inconsistent screen margins.
- Excessive empty areas.
- Crowded content.
- Different spacing rules on visually similar screens.

---

## 4.4 Corner radius

Use a controlled radius system.

- Small controls: 10–12px.
- Standard controls: 12–16px.
- Icon containers: 14–18px.
- Standard cards: 18–22px.
- Hero surfaces: 24–28px.
- Pills: fully rounded.

Do not make every component excessively rounded.

The product must remain professional, not childish.

---

## 4.5 Claymorphism surface system

Claymorphism must be subtle, selective, and intentional.

The visual effect should create a tactile quality without making the application look inflated everywhere.

### Raised clay surface

Use:
- A subtle lower-right soft shadow.
- A soft upper-left highlight.
- A slightly elevated surface.
- A controlled shadow blur.
- A consistent corner radius.

### Inset clay surface

Use for:
- Selected interactive wells.
- Pressed controls.
- Certain input surfaces.
- Small interactive status controls.

### Flat surface

Use for:
- Dense data lists.
- Financial records.
- Tables.
- Timelines.
- Chat messages.
- Complex forms.
- Critical operational information.

**Do not apply clay shadows to every widget.**

The interface should alternate between flat, raised, and inset surfaces according to functional purpose.

---

# 05. ANTI-AI-SLOP DESIGN RULES

This section is mandatory.

The final interface must NOT resemble an automatically generated SaaS dashboard.

Avoid the following patterns:

### Generic layout patterns

- Repeating identical four-statistic-card layouts on every page.
- Using a large hero card without a real operational purpose.
- Placing every piece of information inside a rounded rectangle.
- Making every page look like a dashboard.
- Using identical section layouts regardless of module context.
- Adding unnecessary welcome banners.
- Repeating the same visual composition across different screens.

### Generic visual patterns

- Excessive gradients.
- Excessive glassmorphism.
- Excessive neumorphism.
- Random decorative circles.
- Floating decorative elements.
- Oversized icons.
- Emoji as the primary icon system.
- Random pastel combinations.
- Large illustrations without product value.
- Unnecessary visual separators.
- Excessive drop shadows.

### Generic content patterns

- Fake statistics.
- Placeholder charts.
- Invented operational data.
- Repeated dummy user avatars.
- Unnecessary motivational messages.
- Empty cards that provide no actionable information.

### Design quality requirement

Every screen must have:
- A clear purpose.
- A recognizable information hierarchy.
- A distinct layout appropriate to its workflow.
- Consistent component styling.
- Meaningful interactions.
- Appropriate information density.

**Do not optimize screenshots at the expense of actual usability.**

---

# 06. MOBILE APPLICATION ARCHITECTURE

Target platform:
Android.

Target viewport:
360px–430px.

Optimize for:
- Real mobile devices.
- One-handed interactions.
- Natural scrolling.
- Android system navigation.
- Keyboard interaction.
- Safe areas.
- Different screen densities.
- Long operational content.

Use responsive Flutter layouts.

Avoid hardcoded positioning that breaks on different devices.

Do not use fixed heights for content-heavy sections when dynamic content may vary.

Ensure:
- No overflow.
- No clipped text.
- No overlapping buttons.
- No hidden form fields.
- No bottom navigation covering content.
- No keyboard overlap with important actions.

All touch targets should be comfortably interactive, preferably around 48dp where appropriate.

---

# 07. NAVIGATION AND INFORMATION PRESENTATION

Inspect the existing navigation architecture and preserve its destinations.

Do not invent new primary navigation items.

Do not remove existing destinations.

Improve the visual clarity of the current navigation.

The navigation should make it obvious:
- Where the user is.
- Which project is active.
- Which section is selected.
- Whether important notifications exist.
- How to reach important operational features.

If the existing application uses five main navigation tabs, preserve the five destinations and improve their visual presentation.

Navigation labels must be concise and understandable.

Selected states must be immediately recognizable.

Do not use icon-only navigation when labels are important for comprehension.

---

# 08. ROLE-AWARE DESIGN

AIEM has four principal project roles:

1. Ketua Pelaksana — project_leader.
2. Koorlap — field_coordinator.
3. Koordinator Divisi — division_coordinator.
4. Anggota Divisi — division_member.

Functional assignments such as secretary, treasurer, logistics, medical, publication, and production must not be treated as additional global roles.

Preserve the existing role and permission system.

Design the interface to present relevant information according to the current user's actual role.

Examples of presentation considerations:

Project Leader:
- Project-level progress.
- Critical operational information.
- Team coordination.
- Important pending decisions.

Field Coordinator:
- Operational readiness.
- Rundown visibility.
- Field execution.
- Important issues.

Division Coordinator:
- Division workload.
- Assigned responsibilities.
- Member progress.
- Pending approvals or requests.

Division Member:
- Personal assignments.
- Upcoming deadlines.
- Relevant communication.
- Assigned operational information.

These are UX presentation guidelines, not permission definitions.

Do not invent new permissions.

Do not expose unauthorized actions.

Do not assume every user has the same responsibilities.

---

# 09. MODULE-SPECIFIC DESIGN REQUIREMENTS

Every existing module must be audited and redesigned.

Do not assume that all modules below are implemented.

Use the actual codebase and product documentation as the source of truth.

## 9.1 Home / Dashboard

The dashboard must immediately answer:

- Which event am I currently working on?
- What should I pay attention to today?
- What tasks are relevant to me?
- What deadlines are approaching?
- What is the current operational condition?
- What information requires action?

Prioritize actionable information.

Avoid:
- Excessive statistic cards.
- Decorative charts.
- Unnecessary greeting banners.
- Oversized illustrations.
- Repetitive content.

The home screen should feel calm, organized, and informative.

## 9.2 Project Management

Prioritize:
- Project identity.
- Event information.
- Project status.
- Team structure.
- Relevant project actions.
- Project switching.

The active project must remain visually recognizable.

## 9.3 Division Management

Prioritize:
- Division hierarchy.
- Division identity.
- Coordinator.
- Members.
- Responsibilities.
- Workload.
- Division-specific progress.

Make team structures easy to understand.

## 9.4 Task Management

Prioritize:
- Task title.
- Task status.
- Priority.
- Deadline.
- Assignee.
- Division.
- Dependencies where implemented.
- Task progress.
- Filtering and sorting.

Task lists must be highly scannable.

Users should understand the important state of a task without opening its detail page.

Avoid oversized task cards.

## 9.5 Task Detail

Organize:
- Task title.
- Description.
- Status.
- Priority.
- Responsible members.
- Deadline.
- Checklist.
- Comments.
- Attachments.
- History.
- Related actions.

Keep important actions accessible.

Do not hide essential information inside excessive nested sections.

## 9.6 Progress Dashboard

Present:
- Overall progress.
- Division progress.
- Task distribution.
- Outstanding work.
- Blockers.
- Relevant activity indicators.

Use charts only when they provide useful information.

Use appropriate chart types and meaningful labels.

Never introduce fake metrics.

## 9.7 Rundown Management

The rundown is an operationally important module.

Prioritize:
- Time.
- Activity.
- Location.
- Person in charge.
- Responsible division.
- Current status.
- Category.
- Relevant change information.

Use a clear chronological hierarchy.

Avoid decorative timelines that reduce information density.

## 9.8 Live Rundown

This screen must be optimized for real event execution.

Prioritize:
- Current activity.
- Upcoming activity.
- Delayed activity.
- Operational status.
- Responsible person.
- Important quick actions.

Critical information must be visible immediately.

Avoid excessive animations.

The interface must remain easy to read in busy operational environments.

## 9.9 Meeting Notes

Preserve the actual meeting-notes functionality.

Prioritize:
- Meeting title.
- Date.
- Participants.
- Agenda.
- Structured notes.
- Decisions.
- Action items.
- Responsible persons.

Do not introduce audio transcription or AI meeting summaries unless explicitly supported by the current product specification and implementation.

## 9.10 Communication Rooms

Communication should feel familiar and efficient.

Prioritize:
- Room identity.
- Room categories.
- Unread messages.
- Latest message preview.
- Sender information.
- Relevant notifications.

## 9.11 Direct Messaging

Prioritize:
- Message readability.
- Clear sender identity.
- Timestamps.
- Message grouping.
- Attachments where supported.
- Input usability.
- Keyboard behavior.

Avoid unnecessary visual decoration.

## 9.12 Documents and Correspondence

Prioritize:
- Document categories.
- File names.
- Document metadata.
- Document status.
- Search.
- Filtering.
- File actions.
- Relevant access information.

Make document browsing efficient.

## 9.13 Blueprint and Logistics

Prioritize:
- Spatial information.
- Location identification.
- Equipment information.
- Logistics assignments.
- Operational status.
- Relevant relationships between blueprint, logistics, and finance.

Do not force a card-based design on spatial interfaces.

## 9.14 Finance and RAB

Financial accuracy must be the primary priority.

Prioritize:
- Budget.
- Income.
- Expenses.
- Financial categories.
- Transaction details.
- Reimbursement status.
- Financial records.

Use precise currency formatting.

Maintain clear number alignment.

Avoid excessive clay surfaces and decorative charts.

## 9.15 Reimbursement

Prioritize:
- Submission information.
- Amount.
- Proof of transaction.
- Request status.
- Responsible reviewer.
- Relevant actions.

Status and monetary values must be immediately understandable.

## 9.16 Publication and Documentation

Prioritize:
- Content information.
- Publication status.
- Assigned personnel.
- Media assets.
- Deadlines.
- Documentation organization.

## 9.17 Medical and Security

Prioritize:
- Operational readiness.
- Relevant personnel.
- Important information.
- Incident status.
- Immediate actions where implemented.

Use clear severity indicators.

Do not use decorative colors that obscure the seriousness of operational information.

## 9.18 Evaluation and Legacy

Prioritize:
- Evaluation categories.
- Findings.
- Lessons learned.
- Recommendations.
- Project history.
- Reusable knowledge.

The interface should make previous event knowledge easy to understand and revisit.

---

# 10. COMPONENT LIBRARY

Create a coherent and reusable presentation system.

Inspect existing widgets before introducing new ones.

Improve or consolidate components when appropriate.

Potential components:

Application:
- AppScaffold.
- AppHeader.
- ProjectSwitcher.
- BottomNavigation.
- SectionHeader.
- PageContainer.

Information:
- SummaryTile.
- InformationRow.
- StatusIndicator.
- PriorityIndicator.
- ProgressIndicator.
- MemberAvatar.
- MetadataLabel.

Operations:
- TaskItem.
- TaskDetailSection.
- DivisionItem.
- RundownTimelineItem.
- ActivityStatus.
- OperationalAlert.

Communication:
- CommunicationRoomItem.
- MessageBubble.
- MessageComposer.
- AnnouncementItem.

Forms:
- AppTextField.
- SearchField.
- AppDropdown.
- DateSelector.
- FilterSheet.
- ConfirmationDialog.

Feedback:
- LoadingState.
- EmptyState.
- ErrorState.
- OfflineState.
- SuccessFeedback.
- Snackbar.

Each component must have:
- Consistent dimensions.
- Consistent spacing.
- Consistent typography.
- Consistent interaction states.
- Appropriate semantic colors.
- Responsive behavior.

Avoid duplicate components that serve the same purpose.

Do not create unnecessary abstraction.

---

# 11. MICRO-INTERACTION AND MOTION DESIGN

Animations must feel subtle and purposeful.

Allowed:
- Short page transitions.
- Soft press feedback.
- Selected-state transitions.
- Progress updates.
- Lightweight loading feedback.
- Smooth expandable sections.
- Subtle bottom sheet transitions.

Avoid:
- Excessive bounce effects.
- Constant floating animations.
- Large decorative movement.
- Long transitions.
- Unnecessary parallax.
- Animation that blocks user actions.

Motion must support comprehension.

Performance must remain smooth on mid-range Android devices.

---

# 12. ACCESSIBILITY AND RESPONSIVE QUALITY

Ensure:
- Readable text.
- Sufficient contrast.
- Clear component boundaries.
- Accessible touch targets.
- Meaningful semantic labels.
- Logical focus order.
- Clear form errors.
- Keyboard-safe layouts.
- Appropriate screen-reader semantics.
- Text scaling support where feasible.
- No status communicated only by color.

Test realistic mobile widths and content lengths.

Do not optimize exclusively for one screenshot size.

---

# 13. STRICT EXISTING FUNCTIONALITY PRESERVATION

This is a critical engineering requirement.

Before editing any screen, inspect its dependencies.

Preserve:
- Existing routes.
- Existing navigation destinations.
- Existing state management.
- Existing API integrations.
- Existing data models.
- Existing authentication.
- Existing role-based permissions.
- Existing form validation.
- Existing CRUD operations.
- Existing business rules.
- Existing file operations.
- Existing real-time behavior.
- Existing error handling.

Do not:
- Replace backend functionality with local dummy data.
- Replace API calls with hardcoded values.
- Remove working controls.
- Remove existing screens.
- Change business logic for visual convenience.
- Break authentication.
- Change database structure.
- Modify API contracts.
- Introduce unrelated dependencies.
- Create fake buttons.
- Leave unfinished placeholder screens.

You may reorganize presentation code if the behavior remains unchanged.

Backend architecture remains FastAPI + Python + MySQL on VPS.

Do not introduce Supabase or replace the existing backend architecture.

If an existing screen contains functionality that is not fully understood, investigate before modifying it.

When uncertain, preserve the original implementation.

---

# 14. EXECUTION STRATEGY

Do not immediately modify the entire codebase.

Work in controlled phases.

## PHASE 1 — PRODUCT AND CODEBASE AUDIT

Inspect:
- Flutter project structure.
- Existing screen files.
- Shared widgets.
- Navigation.
- State management.
- Models.
- API services.
- Authentication.
- Role-based presentation.
- Existing dependencies.
- Existing tests.
- Existing design documentation.

Create an inventory of all implemented screens.

For each screen, identify:
1. Its operational purpose.
2. Its existing interactions.
3. Its data dependencies.
4. Its visual problems.
5. Its redesign requirements.
6. Potential regression risks.

Do not begin visual implementation before understanding the existing application.

## PHASE 2 — DESIGN SYSTEM FOUNDATION

Create a unified design system.

Define:
- Color tokens.
- Typography tokens.
- Spacing tokens.
- Radius tokens.
- Elevation tokens.
- Clay surface tokens.
- Component specifications.
- Interaction states.
- Responsive rules.

Implement the system through reusable Flutter code.

Avoid scattering arbitrary styling values throughout the application.

## PHASE 3 — APPLICATION SHELL

Redesign:
- Main application scaffold.
- Navigation.
- Header.
- Project context.
- Shared page layout.
- Global interactions.

Validate the application shell before proceeding.

## PHASE 4 — CORE SCREEN REDESIGN

Start with:
1. Home / Dashboard.
2. Task Management.
3. Task Detail.
4. Rundown.
5. Communication.

Implement and review each screen before moving forward.

Do not stop after redesigning the home screen.

## PHASE 5 — REMAINING MODULES

Continue redesigning all other implemented modules.

Each module must use the shared design system while maintaining its own appropriate information architecture.

## PHASE 6 — FUNCTIONAL REGRESSION AUDIT

Verify every original interaction.

Compare the original behavior with the redesigned implementation.

Check:
- Navigation.
- Buttons.
- Forms.
- Validation.
- Search.
- Filters.
- Sorting.
- Dialogs.
- Bottom sheets.
- Data loading.
- API submissions.
- Permission behavior.
- Error handling.

No feature may silently disappear.

## PHASE 7 — VISUAL QUALITY ASSURANCE

Inspect the actual rendered application.

Use screenshots from realistic Android viewport sizes.

Evaluate:
- Layout alignment.
- Typography.
- Spacing.
- Content density.
- Component consistency.
- Contrast.
- Text wrapping.
- Overflow.
- Safe areas.
- Keyboard behavior.
- Navigation.
- Empty states.
- Error states.
- Loading states.

Fix visible defects before declaring a screen complete.

## PHASE 8 — FINAL VERIFICATION

Run:
- Flutter analyze.
- Existing automated tests.
- Build verification.
- Relevant navigation checks.
- Responsive checks.
- Functional regression checks.

Do not claim a successful build or test unless it was actually executed.

---

# 15. VISUAL QUALITY GATES

Every redesigned screen must pass these criteria.

### Product quality

- Does it look like a professional startup product?
- Does it have a recognizable visual identity?
- Does it feel coherent with other AIEM screens?

### UX quality

- Can users understand the screen's purpose quickly?
- Is the most important information immediately visible?
- Are primary actions easy to find?
- Is information density appropriate?

### Visual quality

- Is spacing precise?
- Is typography consistent?
- Are alignments clean?
- Are colors restrained?
- Are shadows subtle?
- Is claymorphism used intentionally?

### Technical quality

- Does the screen work on realistic mobile dimensions?
- Does scrolling behave correctly?
- Are all controls functional?
- Is existing data still connected?
- Are original permissions preserved?

A screen must not be considered complete if it fails any critical criterion.

---

# 16. DESIGN REVIEW AND SELF-CRITIQUE

Before accepting each screen, conduct an internal design review.

Act as a highly critical principal designer.

Look for:
- Generic AI-generated layouts.
- Inconsistent margins.
- Unnecessary cards.
- Weak information hierarchy.
- Oversized components.
- Excessive whitespace.
- Poor typography.
- Unclear status indicators.
- Inconsistent icon styles.
- Inappropriate clay effects.
- Unnecessary decoration.
- Broken responsive behavior.

Do not accept the first implementation simply because it looks attractive.

Iterate until the result feels deliberate, refined, and production-ready.

**Prefer a simpler, more precise screen over a visually complicated screen.**

---

# 17. DEFINITION OF DONE

The redesign is complete only when:

1. All existing screens have been audited.
2. All implemented screens have received appropriate visual improvements.
3. The entire application follows one design system.
4. Every module retains its own appropriate information architecture.
5. The design looks cohesive and professionally executed.
6. Claymorphism is subtle and consistent.
7. No excessive AI-generated visual patterns remain.
8. All existing features remain available.
9. All original interactions continue working.
10. No real data integration has been replaced with mock data.
11. Role-based permissions remain intact.
12. Responsive behavior is verified.
13. Flutter analysis has been executed.
14. Build verification has been executed.
15. Regression issues introduced by the redesign have been resolved.

---

# 18. FINAL DELIVERY REPORT

At completion, provide a concise but complete report.

Include:

### A. Redesign Summary
Describe the overall visual transformation.

### B. Screens Redesigned
List every screen that was actually redesigned.

### C. Design System
List the design tokens and reusable components implemented.

### D. Files Changed
List important modified and newly created files.

### E. Functionality Preservation
Explain how existing workflows and integrations were preserved.

### F. Quality Assurance
Report actual results of:
- Flutter analysis.
- Automated tests.
- Build verification.
- Visual inspection.
- Regression testing.

### G. Remaining Issues
List anything incomplete, blocked, or requiring human review.

Never claim completion for work that has not actually been verified.

---

# FINAL DIRECTIVE

Build the visual experience that AIEM deserves.

AIEM must not look like:
- A generic Flutter template.
- A generated SaaS dashboard.
- A habit tracker with event-management labels.
- A Dribbble concept that is difficult to use.
- A collection of disconnected screens.

It must look and behave like a cohesive, mature, premium event operations product.

The interface should be calm, precise, confident, and operationally intelligent.

Use claymorphism to create character.

Use disciplined typography to create clarity.

Use excellent information architecture to create usability.

Use consistent components to create product identity.

Use careful engineering to preserve reliability.

**DO NOT REBUILD THE PRODUCT. REDESIGN THE EXISTING PRODUCT TO A MUCH HIGHER STANDARD.**

The final result must be visually impressive, functionally reliable, and ready to be evaluated as a serious startup product.