class Types::ProductTriggersType < Types::BaseObject
  field :content_updates, [Types::ContentUpdateType], null: true
  field :show_pmf_survey, Boolean, null: true
  field :errors, [Types::ErrorType], null: true
end
