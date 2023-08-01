module ZetaPay
  class TagIssuer
    attr_reader :user, :name, :tag, :errors
    def initialize(user:, name:)
      @user = user
      @name = name
    end

    def process
      create_and_activate_tag
    rescue ActiveRecord::RecordInvalid => e
      current_tag&.update(deleted_at: nil)
      if e.record.errors[:name].present?
        @errors = [{ name: 'That tag is not available.' }]
      else
        @errors = e.record.errors.messages
      end
      false
    end

    private

    def create_and_activate_tag
      current_tag&.update(deleted_at: Time.current)
      if existing_tag.present?
        @tag = existing_tag.tap { |t| t.update(deleted_at: nil) }
      else
        @tag = ZetaTag.create!(user: user, name: name.parameterize)
      end
    end

    def current_tag
      user.zeta_tags.active
    end

    def existing_tag
      @existing_tag ||= user.zeta_tags.find_by(name: name.parameterize)
    end

    def current_tag
      @current_tag ||= user.zeta_tags.active
    end
  end
end
