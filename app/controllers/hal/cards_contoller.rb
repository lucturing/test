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

      unless params[:card_modality].present?
        return(
          render status: 403,
                 json: {
                   error: 'missing required argument card modality'
                 }
        )
      end

      card = user.cards.where(modality: card_modality)
      updater = Cards::Updater.new(card: card, user: user)
      unless card.status == 'active'
        return(
          render status: 403,
                 json: {
                   error: 'card cannot be frozen unless it is already active'
                 }
        )
      end

      updater.update_status(new_status: 'suspended')

      if updater.errors.present?
        return render status: 400, json: { ok: false }
      else
        render status: 200, json: { ok: true }
      end
    end
  end
end
