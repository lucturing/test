module Mutations
  class SendTaxFilingEmail < BaseMutation
    description 'Sends an email with a secure link for filing taxes'

    field :ok, Boolean, null: false

    def resolve
      TaxesMailer.secure_link(user: current_user).deliver
      return OpenStruct.new(ok: true)
    end
  end
end
