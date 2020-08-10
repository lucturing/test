module Types
  class StatementType < BaseObject
    description 'A statement record'

    field :id, ID, null: true
    field :date, String, null: true
    def date
      @object.date.strftime('%Y-%m-%d')
    end
    field :scope, String, null: true
    field :url, String, null: true
  end
end
