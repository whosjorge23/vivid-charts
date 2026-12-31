# Publishing checklist

1. Confirm the copyright holder and MIT license. Review source and demo for any private material.
2. Verify that GitHub Actions passes on [main](https://github.com/whosjorge23/vivid-charts/actions). Check the demo and previews in Xcode and fix any issues before releasing.
3. Update the README installation example with the new version, record the release date in the changelog and commit the changes to main.
4. Tag the release commit and push the tag.

```sh
git tag -a "${VERSION:?Set VERSION to the new release number}" -m "VividCharts $VERSION"
git push origin "refs/tags/$VERSION"
```

5. Create a GitHub release for the tag and submit the repository URL at https://swiftpackageindex.com/add-a-package.
6. Install the remote package in Gym Bro, removing the previous local package reference to avoid duplicate products.
