module Types
  module Input
    class CxComplaintTranInputType < Types::BaseInputObject
      argument :tran_id,
               ID,
               required: true,
               description:
                 'ID of the transaction record this complaint is associated with'

      argument :dispute_id,
               String,
               required: false,
               description:
                 'ID of the transaction dispute in TP this complaint is associated with'
    end
  end
end
