module Cards
  class AdminFreeze
    attr_reader :card,
                :admin,
                :initial_status,
                :initial_frozen_at,
                :initial_freeze_status,
                :errors

    def initialize(card:, admin:)
      @card = card
      @admin = admin
      @initial_freeze_status = card.admin_frozen
      @initial_frozen_at = card.admin_frozen_at
      @initial_status = card.status
      @errors = []
    end

    def apply
      validate_initial_status
      return false if errors.present?

      apply_changes(freeze: true)

      errors.blank?
    end

    def defrost
      validate_initial_status
      return false if errors.present?

      apply_changes(freeze: false)

      errors.blank?
    end

    private

    def validate_initial_status
      if card.terminated? || card.unactivated?
        errors << {
          admin_freeze: "Cannot modify admin freeze on a #{card.status} card"
        }
      end
    end

    def updater
      @updater ||= Cards::Updater.new(card: card, user: card.user)
    end

    def apply_changes(freeze:)
      action = freeze ? 'freeze' : 'unfreeze'
      new_status = freeze ? ::Card::SUSPENDED : ::Card::ACTIVE

      if card.update(
           admin_frozen: freeze,
           admin_frozen_at: freeze ? Time.current : nil
         )
        unless card.status == new_status
          updater.update_status(new_status: new_status)
          @errors += updater.errors if updater.errors.present?
        end
      else
        errors << { admin_freeze: "Could not #{action} card" }
      end

      if errors.present? || card.reload.status != new_status
        SystemLog.create(
          creator: admin,
          context: 'admin_action',
          event: "admin_#{action}_card",
          source: card,
          message: "An error occurred attempting to #{action} a card",
          data: {
            card_id: card.id,
            errors: errors
          }
        )
        card.update(
          admin_frozen: initial_freeze_status,
          admin_frozen_at: initial_frozen_at
        )
      else
        SystemLog.create(
          creator: admin,
          context: 'admin_action',
          event: "admin_#{action}_card",
          source: card,
          message: "#{admin.first_name} #{freeze ? 'froze' : 'unfroze'} a card",
          data: {
            card_id: card.id
          }
        )
      end
    end
  end
end
