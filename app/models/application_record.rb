class ApplicationRecord < ActiveRecord::Base
  primary_abstract_class

  # Montants FCFA : on accepte "25 000" ou "25 000" dans les formulaires
  def self.fcfa_attribute(*names)
    names.each do |name|
      define_method("#{name}=") do |value|
        value = value.gsub(/[\s  ]/, "") if value.is_a?(String)
        super(value)
      end
    end
  end
end
