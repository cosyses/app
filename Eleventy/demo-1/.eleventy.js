// https://www.11ty.dev/docs/config/
module.exports = function (eleventyConfig) {
  // Files that are copied as they are
  eleventyConfig.addPassthroughCopy('css')
  eleventyConfig.addPassthroughCopy('js')
  eleventyConfig.addPassthroughCopy('favicon.svg')
  // Describes the project, not a page of the website
  eleventyConfig.ignores.add('README.md')
  eleventyConfig.addGlobalData('mode', process.argv.includes('--serve') ? 'development' : 'production')
}
