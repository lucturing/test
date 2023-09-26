module Types
  module Enum
    class CardTemplateType < Base
      graphql_name 'CardTemplateType'
      description 'Type of template for a card'

      Card.templates.keys.each { |template| value template.to_s }
    end
  end
end
