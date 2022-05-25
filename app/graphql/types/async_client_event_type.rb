class Types::AsyncClientEventType < ::Types::BaseObject
  field :id, ID, null: true
  field :target, String, null: true
  field :name, String, null: true
  field :data_json, String, null: true
  def data_json
    @object.data.to_json
  end
end
