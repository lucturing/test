module Mutations
  class CreateAnalyticsEvent < BaseMutation
    description 'Create an analytics event'

    argument :name, String, required: true
    argument :source, String, required: false
    argument :target, String, required: false
    argument :data, String, required: false
    argument :global_id, String, required: false
    argument :duuid, String, required: false
    argument :product_test_name, String, required: false

    field :ok, Boolean, null: false

    def resolve(
      name:,
      source: nil,
      target: 'system',
      data: nil,
      global_id: nil,
      utm_data: {},
      duuid: nil,
      product_test_name: nil
    )
      return OpenStruct.new(ok: false) unless current_user

      app_version = current_app_version&.gsub('.', '')&.to_i

      new_cached_user_data = {
        last_ip: request_ip.presence || current_user.last_ip,
        last_app_version: app_version.presence || current_user.last_app_version
      }.compact

      current_user.update(new_cached_user_data)

      data = JSON.parse(data || '{}').with_indifferent_access

      e =
        AnalyticsEvent.new(
          user: current_user,
          duuid:,
          name:,
          target:,
          source:,
          data:,
          ip_address: request_ip
        )
      if product_test_name.present?
        ProductTests::EventTracker.new(
          product_test_name:,
          event: name,
          user: current_user,
          interaction: data[:interaction],
          data:
        ).process
      end
      OpenStruct.new(ok: e.save ? true : false)
    end

    def global_id_cookie
      cookies['zeta_glob_id']
    end
  end
end
