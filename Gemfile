source "https://rubygems.org"

ruby ">= 3.2.0"

gem "rails", "~> 8.0.0"
gem "propshaft"          # assets (CSS / JS)
gem "pg", "~> 1.5"       # PostgreSQL (cahier des charges)
gem "puma", ">= 6.0"
gem "bcrypt", "~> 3.1"   # mots de passe hachés (ENF4)
gem "csv"                # export CSV (EF17)
gem "tzinfo-data", platforms: %i[windows jruby]
gem "bootsnap", require: false

group :development, :test do
  gem "debug", platforms: %i[mri windows], require: "debug/prelude"
end
