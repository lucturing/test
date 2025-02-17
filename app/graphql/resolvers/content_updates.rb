module Resolvers
  class ContentUpdates < BaseResolver
    argument :app_version, String, required: true

    type [Types::ContentUpdateType], null: true

    def resolve(app_version:)
      return ContentUpdate.none unless current_user

      unless current_user.seen_ftes.include?('first_login')
        current_user.seen_ftes << 'first_login'
        current_user.save
        return ContentUpdate.none
      end
      queryable_version = app_version.gsub('.', '').to_i

      segments = ['unrestricted']
      segments << 'vip' if current_user.accounts.any?(&:is_vip?)

      segments << if current_user.households.detect(&:zeta_plus_subscribed?).present?
                    'subscribed'
                  else
                    'not_subscribed'
                  end

      updates =
        if current_user.last_seen_content_update_id
          ContentUpdate.where(
            'id > ?',
            current_user.last_seen_content_update_id
          )
        else
          ContentUpdate.all
        end.where(segment: segments)
        .where('app_version <= ?', queryable_version)
        .order(created_at: :desc)
        .limit(3)

      if updates.present?
        current_user.last_seen_content_update_id = updates.first.id
      end
      current_user.last_app_version = queryable_version
      current_user.save

      updates
    end
  end
end
