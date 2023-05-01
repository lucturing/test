module Heimdall
  class User
    class << self
      def find_by_id(id, auth_expires_at: nil)
        resource = "/admin/users?id=#{id}"
        resource += "&expires_at=#{auth_expires_at.to_s}" if auth_expires_at
        Client.get(resource: resource)
      end

      def find_by_email(email)
        Client.get(
          resource: "/admin/users?email=#{URI.encode_www_form_component(email)}"
        )
      end

      def find_by_phone_number(phone_number)
        Client.get(resource: "/admin/users?phone_number=#{phone_number}")
      end

      def get_auth_token_for_id(id, auth_expires_at: nil)
        find_by_id(id, auth_expires_at: auth_expires_at)&.data&.auth_token
      end

      def create(data: {})
        Client.post(resource: '/users', data: data)
      end

      def update(id:, data: {})
        Client.patch(resource: "/admin/users?id=#{id}", data: data)
      end

      def clear_phone_number(id:, data: {})
        Client.post(
          resource: "/admin/users/clear_phone_number?id=#{id}",
          data: data
        )
      end

      def destroy(id)
        Client.delete(resource: "/admin/users?id=#{id}")
      end

      def backfill_create(data:)
        Client.post(resource: '/admin/users/backfill_create', data: data)
      end
    end
  end
end
