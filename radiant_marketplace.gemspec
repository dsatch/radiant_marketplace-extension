require_relative "lib/radiant_marketplace/version"

Gem::Specification.new do |spec|
  spec.name        = "radiant_marketplace"
  spec.version     = RadiantMarketplace::VERSION
  spec.authors     = [ "Craig Ambrose", "Robert Guthrie", "Benny Degezelle", "Dean Satchell" ]
  spec.homepage    = "https://github.com/dsatch/radiant_marketplace-extension"
  spec.summary     = "Marketplace for Radiant CMS."
  spec.description = "The NZFFA and Specialty Timbers NZ marketplace extension, on its way to Rails 8."
  spec.license     = "MIT"

  spec.required_ruby_version = ">= 3.3"

  spec.metadata["homepage_uri"]    = spec.homepage
  spec.metadata["source_code_uri"] = spec.homepage

  spec.files = Dir.chdir(File.expand_path(__dir__)) do
    Dir["lib/radiant_marketplace.rb", "lib/radiant_marketplace/**/*", "README.md"]
  end
end
