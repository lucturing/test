class Hal::CardsController < Hal::BaseController
  def freeze
    unless params[:ivr_key_1].present? && params[:ivr_key_2].present?
      return(
        render status: 403,
               json: {
                 error: 'ivr_key_1 and ivr_key_2 must be present and valid'
               }
      )
    end

    user =
      User.find_by(ivr_key_1: params[:ivr_key_1], ivr_key_2: params[:ivr_key_2])

    unless user
      return(
        render status: 403,
               json: {
                 error: 'ivr_key_1 and ivr_key_2 must be present and valid'
               }
      )

      ok = false

      user
        .cards
        .active
        .map do |card|
          updater = Cards::Updater.new(card: card, user: user)
          updater.update_status(new_status: 'suspended')
          if updater.errors.present?
            Sentry.capture_message(
              'Card failed to suspend from HAL',
              extra: {
                card_id: card.id
              }
            )
          else
            ok = true
          end
        end

      render status: 200, json: { ok: ok }
    end
  end
end
