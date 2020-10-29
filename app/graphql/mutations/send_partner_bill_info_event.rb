module Mutations
  class SendPartnerBillInfoEvent < BaseMutation
    description 'Send partner the notifications about their portion of the bill info'

    field :ok, Boolean, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve
      unless current_user
        return(
          OpenStruct.new(
            ok: false, errors: [error_response('user', 'must be signed in')]
          )
        )
      end

      if RecurringTransfer.where(
           creator_id: [current_user.id, current_user.partner.id].compact
         ).present?
        return OpenStruct.new(ok: true, errors: [])
      end

      ActivityEvent.create(
        event: Activity::Transfers::BillInfoTransferCreated::EVENT,
        user: current_user.partner,
        meta: { async: true }
      )
      OpenStruct.new(ok: true, errors: [])
    end
  end
end
