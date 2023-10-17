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
               required: true,
               description: 'The amount to be disbursed'
      argument :priority,
               Integer,
               required: false,
               description: 'The priority of the disbursement',
               default_value: 0
      argument :transfer_context,
               Types::Enum::TransferContext,
               required: false,
               description:
                 'The context of the transfer (zeta_pay vs. standard transfer)',
               default_value: Transfer::DEFAULT_CONTEXT
      argument :zeta_payee_id,
               ID,
               required: false,
               description:
                 'The ID of the Zeta payee to receive the disbursement'
    end
  end
end
