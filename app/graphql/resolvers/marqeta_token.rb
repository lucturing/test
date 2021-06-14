module Resolvers
  class MarqetaToken < BaseResolver
    type String, null: true

    argument :id,
             ID,
             required: true,
             description:
               'The ID of the card to retrieve the token for Marqeta.js for'

    def resolve(id:)
      return nil unless current_user
      card = current_user.cards.find_by(id: id)

      unless card && card.tp_id &&
               card.bank_client != Vault::Client::TP_MISER_KEY
        return nil
      end

      response =
        card.vault_client.card_api.get_marqeta_token(id: card.tp_id)&.data

      response&.data && response.data['token'] ? response.data['token'] : nil
    end
  end
end
