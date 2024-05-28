module Resolvers
  class NewCardFeeCode < BaseResolver
    argument :account_id,
             ID,
             required: true,
             description: 'The ID of the account the card will be for'
    argument :companion_id,
             ID,
             required: false,
             description: 'The ID of the companion the card will be issued to'

    type String, null: true

    def resolve(account_id:, is_companion: false)
      return Cards::FeeCodeDeriver::ACTIVE_REPLACEMENT_CODE unless current_user
      account = current_user.accounts.open.find_by(id: account_id)
      return Cards::FeeCodeDeriver::ACTIVE_REPLACEMENT_CODE unless account

      companion = account.companions.find_by(id: companion_id)

      deriver =
        Cards::FeeCodeDeriver.new(
          account: account,
          user: current_user,
          companion: companion
        )
      deriver.requires_charging? ? deriver.fee_code : nil
    end
  end
end
