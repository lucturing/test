module Cards
  class AdminFreeze
    attr_reader :card, :admin, :errors

    def initialize(card:, admin:)
      @card = card
      @admin = admin
      @errors = []
    end

    def apply
      validate_initial_status
      return false if errors.present?

      if card.update(admin_frozen: true)
        updater.update_status(
          new_status: ::Card::SUSPENDED,
          skip_notification: true
        )
        @errors += updater.errors if updater.errors.present?
      else
        errors << { admin_freeze: 'Could not freeze card' }
      end

      errors.blank?
    end

    def release
      validate_initial_status
      return false if errors.present?

      card.update(admin_frozen: false)
      updater.update_status(new_status: ::Card::ACTIVE, skip_notification: true)
    end

    private

    def validate_initial_status
      if card.terminated?
        errors << {
          admin_freeze: 'Cannot modify admin freeze on a terminated card'
        }
      end

      if card.unactivated?
        errors << {
          admin_freeze: 'Cannot modify admin freeze on an unactivated card'
        }
      end
    end

    def updater
      @updater ||= Cards::Updater.new(card: card, user: card.user)
    end
  end
end
