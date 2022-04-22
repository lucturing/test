module Limits
  class UpdateVirtualCardLimitJob < ActiveJob::Base
    queue_as :low

    def perform(account_id:)
      account = Account.find(account_id)

      account
        .cards
        .virtual
        .activated
        .each do |card|
          Limits::UpdaterJob.perform_later(
            obj_id: card.id,
            obj_class: card.class.name
          )
        end
    end
  end
end
