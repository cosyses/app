// https://www.11ty.dev/docs/config/
export default function (eleventyConfig) {
  // Files that are copied as they are
  eleventyConfig.addPassthroughCopy('css')
  eleventyConfig.addPassthroughCopy('favicon.svg')
  // Describes the project, not a page of the website
  eleventyConfig.ignores.add('README.md')
}
