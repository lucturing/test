module Users
  class GenerateDefaultZetaTag
    attr_reader :user

    def initialize(user:)
      @user = user
    end

    def process
      return true if user.zeta_tags.active.present?

      name = user.name.parameterize.truncate(45, omission: '')
      if ZetaTag.exists?(name: name)
        name =
          user
            .name
            .parameterize
            .truncate(41, omission: '')
            .concat("-#{random_number}")
      end
      issuer = ZetaPay::TagIssuer.new(user: user, name: name)
      issuer.process

      if issuer.errors.present?
        ErrorLog.create(
          message: "#{self.class} failed for user #{user.id}",
          data: {
            errors: issuer.errors.as_json,
            user_id: user.id
          }
        )
      else
        true
      end
    rescue StandardError => e
      ErrorLog.create(
        message: "#{self.class} failed for user #{user.id}",
        data: {
          error: e.message,
          backtrace: e.backtrace,
          user_id: user.id
        }
      )
    end

    private

    def random_number
      ('0'..'9').to_a.sample(4).join
    end
  end
end
