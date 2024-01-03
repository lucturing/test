class Types::AsyncClientEventType < ::Types::BaseObject
  field :id, ID, null: true
  field :target,
        String,
        null: true,
        description:
          'The end target of what this event is for, e.g. firebase or user'
  field :name,
        String,
        null: true,
        description: 'The name of the event to trigger / decision'
  field :data_json,
        String,
        null: true,
        description: 'A JSON string of ancillary data'
  def data_json
    @object.data.to_json
  end
  field :obj,
        Types::Union::TransferrableSource,
        null: true,
        description: 'The object that is targeted'
  field :obj_id, ID, null: true, description: 'The ID of the object'
  field :obj_type,
        String,
        null: true,
        description: 'The class name of the object'
end
