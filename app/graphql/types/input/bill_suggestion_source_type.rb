module Types
  module Input
    class BillSuggestionSourceType < Types::BaseInputObject
      argument :obj_type,
               String,
               required: true,
               description:
                 'The class of an object to source bill suggestions from'
      argument :obj_id,
               ID,
               required: true,
               description:
                 'The id of an object to source bill suggestions from'
    end
  end
end
