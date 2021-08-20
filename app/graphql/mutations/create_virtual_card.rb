module Mutations
  class CreateVirtualCard < BaseMutation
    description 'Issue a virtual card for a user to an account'

    argument :account_id,
             ID,
             required: true,
             description: 'The ID of the account to issue the card to'

    field :card, Types::CardType, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(account_id:)
      unless current_user
        return(
          OpenStruct.new(
            card: nil,
            errors: [error_response('user', 'must be signed in')]
          )
        )
      end

      account = current_user.accounts.find_by(id: account_id)

      unless account
        return(
          OpenStruct.new(
            card: nil,
            errors: [
              error_response('account_id', 'That account could not be found')
            ]
          )
        )
      end

      unless account.has_ability?(:virtual_cards)
        return(
          OpenStruct.new(
            card: nil,
            errors: [
              error_response(
                'account_id',
                'This account is not eligible for virtual cards'
              )
            ]
          )
        )
      end
      iss_rec =
        Cards::IssuanceRecorder.new(
          user: current_user,
          account: account,
          card_product: CardProduct.virtual_fbo_card_product,
          skip_auto_enqueue: true
        )
      iss_rec.issue_new_card
      cir = iss_rec.card_issue_record

      unless cir && cir.persisted?
        errors =
          if iss_rec.errors
            iss_rec.errors.map do |err|
              error_response(err.keys[0].to_s, err.values[0])
            end
          else
            error_response(
              'account_id',
              'Could not issue a virtual card. Please contact your concierge.'
            )
          end
        return OpenStruct.new(card: nil, errors: errors)
      end

      issuer = Cards::Issuer.new(card_issue_record: cir)
      issuer.issue
      existing_virtual_card_ids = account.cards.virtual.pluck(:id)

      binding.pry

      # if it was a good sync issuing, return the card
      return OpenStruct.new(card: issuer.card, errors: []) if issuer.card

      # if the issuing returned a 202 for whatever reason, the issuer will
      # sync cards, so we need to know if / which was the new one added
      new_card_ids =
        account.reload.cards.virtual.pluck(:id) - existing_virtual_card_ids
      if new_card_ids.one?
        new_card = Card.find_by(id: new_card_ids.first)
        OpenStruct.new(card: new_card, errors: [])
      elsif new_card_ids.length > 1
        new_card = Card.where(id: new_card_ids.first).order(:created_at).last
        OpenStruct.new(card: new_card, errors: [])
      else
        if cir.reload.processed_at.nil?
          cir.update(disable_processing_set_at: Time.current)
        end
        OpenStruct.new(
          card: nil,
          errors:
            error_response(
              'account_id',
              'Could not issue a virtual card. Please contact your concierge.'
            )
        )
      end
    end
  end
end

Profile
  .where(mailing_street_address_1: nil)
  .map do |profile|
    u = profile.user
    next unless u
    if u.partner && u.partner.profile.mailing_street_address_1
      profile.update(
        mailing_street_address_1: u.partner.profile.mailing_street_address_1,
        mailing_street_address_2: u.partner.profile.mailing_street_address_2,
        mailing_city: u.partner.profile.mailing_city,
        mailing_state: u.partner.profile.mailing_state,
        mailing_zipcode: u.partner.profile.mailing_zipcode
      )
    elsif profile.street_address_1
      profile.update(
        mailing_street_address_1: profile.street_address_1,
        mailing_street_address_2: profile.street_address_2,
        mailing_city: profile.city,
        mailing_state: profile.state,
        mailing_zipcode: profile.zipcode
      )
    end
  end
