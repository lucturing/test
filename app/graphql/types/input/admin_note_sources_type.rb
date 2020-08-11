module Types
  module Input
    class AdminNoteSourcesType < Types::BaseInputObject
      argument :source_type,
               String,
               required: true, description: 'The class of the source object'
      argument :source_id,
               ID,
               required: true, description: 'The id of the source object'
    end
  end
end
