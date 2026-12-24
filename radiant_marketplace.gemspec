require_relative "lib/radiant_marketplace/version"

Gem::Specification.new do |spec|
  spec.name        = "radiant_marketplace"
  spec.version     = RadiantMarketplace::VERSION
  spec.authors     = [ "Craig Ambrose", "Robert Guthrie", "Benny Degezelle", "Dean Satchell" ]
  spec.homepage    = "https://github.com/dsatch/radiant_marketplace-extension"
  spec.summary     = "Marketplace for Radiant CMS."
  spec.description = "Adverts and company listings from a site's members, for anyone to browse and search."
  spec.license     = "MIT"

  spec.required_ruby_version = ">= 3.3"

  spec.metadata["homepage_uri"]    = spec.homepage
  spec.metadata["source_code_uri"] = spec.homepage

  spec.files = Dir.chdir(File.expand_path(__dir__)) do
    Dir["{app,config,db}/**/*", "lib/radiant_marketplace.rb", "lib/radiant_marketplace/**/*", "lib/tasks/**/*", "LICENSE", "README.md"]
  end

  # Members are the reader extension's readers and groups.
  spec.add_dependency "radiant_reader", ">= 4.0.0.alpha"
  # Makes the pictures' sizes, with libvips, which must be installed on the
  # server (brew install vips, apt install libvips42).
  spec.add_dependency "image_processing", "~> 1.14"
  spec.add_dependency "ruby-vips", "~> 2.1"
end
