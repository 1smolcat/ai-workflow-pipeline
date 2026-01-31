# Product Requirements Document (PRD)

## Project Overview

**Project Name:** [PROJECT_NAME]
**Type:** Full-Stack Web Application
**Date:** [DATE]

## Problem Statement

[Describe the problem this project solves. Be specific about who has this problem and why existing solutions are inadequate.]

## Goals & Success Criteria

- [ ] [Goal 1 — measurable outcome]
- [ ] [Goal 2 — measurable outcome]
- [ ] [Goal 3 — measurable outcome]

## Tech Stack

| Layer | Technology | Notes |
|-------|-----------|-------|
| Frontend | [e.g., Next.js 15, React 19] | |
| Styling | [e.g., Tailwind CSS v4] | |
| Backend | [e.g., Next.js API Routes, Express, Fastify] | |
| Database | [e.g., PostgreSQL + Drizzle ORM] | |
| Auth | [e.g., NextAuth.js, Clerk, Supabase Auth] | |
| Hosting | [e.g., Vercel, Railway, AWS] | |
| Testing | [e.g., Vitest, Playwright] | |

## Features

### Feature 1: [Feature Name]

**Priority:** P0 / P1 / P2
**Description:** [What it does]
**User Story:** As a [user type], I want to [action] so that [benefit].

**Acceptance Criteria:**
- [ ] [Specific testable criterion]
- [ ] [Specific testable criterion]

**Technical Notes:** [Any implementation details, constraints, or dependencies]

### Feature 2: [Feature Name]

**Priority:** P0 / P1 / P2
**Description:** [What it does]
**User Story:** As a [user type], I want to [action] so that [benefit].

**Acceptance Criteria:**
- [ ] [Specific testable criterion]
- [ ] [Specific testable criterion]

### Feature 3: [Feature Name]

[Repeat as needed]

## Data Model

```
[Describe your core entities and their relationships]

Example:
User
  - id: uuid (PK)
  - email: string (unique)
  - name: string
  - created_at: timestamp

Post
  - id: uuid (PK)
  - author_id: uuid (FK -> User)
  - title: string
  - content: text
  - published: boolean
  - created_at: timestamp
```

## API Endpoints

| Method | Path | Description | Auth Required |
|--------|------|-------------|---------------|
| GET | /api/example | Description | Yes/No |
| POST | /api/example | Description | Yes/No |

## Pages / Routes

| Route | Description | Components |
|-------|-------------|------------|
| / | Landing page | Hero, Features, CTA |
| /dashboard | Main app view | Sidebar, DataTable |
| /settings | User settings | ProfileForm, SecurityForm |

## Non-Functional Requirements

- **Performance:** [e.g., LCP < 2.5s, API response < 200ms]
- **Security:** [e.g., OWASP top 10 compliance, rate limiting]
- **Accessibility:** [e.g., WCAG 2.1 AA]
- **Browser Support:** [e.g., Last 2 versions of Chrome, Firefox, Safari, Edge]

## Out of Scope

- [Thing explicitly NOT included in v1]
- [Thing explicitly NOT included in v1]

## Open Questions

- [Any unresolved decisions or unknowns]
