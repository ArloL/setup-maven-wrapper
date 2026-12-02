# Setup Maven Wrapper

A GitHub Actions action that downloads the Maven distribution of every Maven
wrapper (`mvnw`) in the repository, with retries and a cache.

Left to the first `./mvnw` call of a build, the download has no retry, so a
single `429` or `404` from Maven Central fails the job.

## Usage

```yaml
- uses: actions/checkout@v7
- uses: ArloL/setup-maven-wrapper@v2612.0.101
- run: ./mvnw --batch-mode verify
```

Pin it to a commit SHA rather than a tag in real workflows.

Put it after any other cache restore, such as `~/.m2/repository`, and before
the first `mvnw` call.

It runs `mvnw --version` in every directory with a `mvnw` that git tracks, up
to five times with a growing pause. On Windows it runs `mvnw.cmd` where there
is one.

## The cache and what it trusts

The wrapper checks a downloaded zip against `distributionSha256Sum`, but runs a
distribution it finds unpacked without checking anything. So the action:

- caches only the zips the jar-based wrapper keeps; the `only-script` wrapper
  keeps none, and downloads again on every run
- deletes every unpacked distribution before the first download, including
  ones another cache restored earlier in the job. The jar-based wrapper unpacks
  again from the zip it checks; the `only-script` wrapper downloads again

Set `distributionSha256Sum` in `.mvn/wrapper/maven-wrapper.properties`, or
nothing checks the zip either.

`MAVEN_USER_HOME` is honoured when set.
