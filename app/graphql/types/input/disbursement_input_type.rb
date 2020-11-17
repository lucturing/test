module Types
  module Input
    class DisbursementInputType < Types::BaseInputObject
      argument :to_id,
               ID,
               required: true,
               description: 'The ID of the object to receive the disbursement'
      argument :to_type,
               String,
               required: true,
               description:
                 'The class of the object to receive the disbursement'
      argument :amount_in_cents,
               Integer,
               required: true, description: 'The amount to be disbursed'
    end
  end
end
