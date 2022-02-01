module Types
  class StatementType < BaseObject
    description 'A statement record'

    field :id, ID, null: true
    field :date, String, null: true
    def date
      @object.date.strftime('%Y-%m-%d')
    end
    field :name, String, null: true
    field :scope, String, null: true
    field :url, String, null: true
    def url
      @object.display_url
    end
  end
end
