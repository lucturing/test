module Types
  module Input
    class LossRecordInputType < Types::BaseInputObject
      argument :account_id,
               ID,
               required: false,
               description: 'The ID of the account that incurred loss'
      argument :category,
               Types::Enum::LossRecordCategoryType,
               required: true,
               description: 'Type of loss incurred'
      argument :loss_in_cents,
               Integer,
               required: true,
               description: 'Amount incurred in this instance in cents'
    end
  end
end
