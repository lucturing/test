module Resolvers
  class NewCardFeeCode < BaseResolver
    argument :account_id,
             ID,
             required: true,
             description: 'The ID of the account the card will be for'

    type String, null: true

    def resolve(account_id:)
      return Cards::FeeCodeDeriver::ACTIVE_REPLACEMENT_CODE unless current_user
      account = current_user.accounts.open.find_by(id: account_id)
      return Cards::FeeCodeDeriver::ACTIVE_REPLACEMENT_CODE unless account

      deriver = Cards::FeeCodeDeriver.new(account: account, user: current_user)
      return nil unless deriver.requires_charging?
      Cards::FeeCodeDeriver.new(account: account, user: current_user).fee_code
    end
  end
end
