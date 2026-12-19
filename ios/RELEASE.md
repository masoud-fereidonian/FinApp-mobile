# CashVoya for iPhone — App Store release

An unsigned archive check exercises the build only. It does not register the app, contact Apple for signing, or create a store listing.

## Publisher setup

- Confirm who operates CashVoya and has rights to provide the service. Review [Apple’s finance and privacy rules](https://developer.apple.com/app-store/review/guidelines/) §3.2.1(viii) and §5.1.1(ix) with the operating entity. Ask Apple for clarification before relying on individual enrollment.
- [Enroll the organization](https://developer.apple.com/programs/enroll/). Use its legal name, D‑U‑N‑S number where applicable, work email and public website. The person enrolling needs authority to bind it to Apple’s agreements.
- Register an explicit bundle identifier owned by the team. The simulator identifier is a placeholder. Create an iOS app record in App Store Connect with the registered identifier and public distribution. Decide which storefronts to enable after checking eligibility and testing each market.

## Release blockers

- The site’s US-only CloudFront restriction affects signup, account recovery, guides and bank management. Keep those flows reachable in each supported market, including for reviewers. Plaid Link currently requests US banks only. Confirm production permissions, country and institution coverage. Do not advertise global bank connectivity.
- Publish a privacy policy and contactable support page. Link the policy from the app and listing. Map actual data collection, retention, deletion, analytics and third-party processing to App Store privacy answers. Check any consent requirements for AI processing.
- Implement [account deletion](https://developer.apple.com/support/offering-account-deletion-in-your-app/) from Profile, including identity confirmation, removal of bank connections and handling of failures. Validate with dedicated test accounts. The current admin tool alone is insufficient.
- Verify sign-in, lock, sign-out, refresh and bank sync on a real iPhone. Check registration and recovery from Safari. Provide Apple review access with populated synthetic data. The existing offline sample does not cover bank syncing.
- Complete screenshots, description, age rating, encryption questionnaire and any regional trader or licensing disclosures. TestFlight testing comes before submitting the selected build to App Review.

## GitHub Actions from Windows

1. Review and merge the release workflow into the default branch when ready. The upload job runs only on a manual dispatch from main.
2. Create a GitHub environment named `app-store`, restrict deployments to main and set a required reviewer where available. Configure environment variables `APPLE_TEAM_ID` and `APPLE_BUNDLE_ID`.
3. Create an App Store Connect team API key with the necessary signing, provisioning and upload permissions. Store its identifiers as environment secrets `ASC_KEY_ID` and `ASC_ISSUER_ID`. Set `ASC_PRIVATE_KEY` to the full multiline contents of the downloaded .p8 file. Keep the key out of chat, source, artifacts and logs.
4. In Actions, run **CashVoya App Store archive** with upload unchecked for a build-only check. After approval, run again with upload selected for a signed upload. Automatic provisioning may change developer portal signing resources. Inspect processing status and any warnings in App Store Connect.
5. Assign the processed build to internal TestFlight testers. A successful upload does not request review or release publicly. After testing and review preparation, submit in App Store Connect and choose manual release so markets can be verified before publication.
