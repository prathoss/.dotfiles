# Rules

- In a project that uses nx, limit parallelism to 2 cores.
- On missing access, such as an expired AWS SSO session, stop. A subagent tells its parent what access is missing and waits. The main agent asks the user to sign in, then the work continues.
