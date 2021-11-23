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
      if current_user
        identity = current_user.reportable_identity
        current_user.update(last_ip: request_ip)
      elsif global_id.present? || global_id_cookie.present?
        identity =
          PfmIdentity.find_by(global_id: (global_id || global_id_cookie))
      end

      data = JSON.parse(data || '{}').with_indifferent_access

      if identity
        identity.update(ip_address: request_ip)
        e =
          AnalyticsEvent.new(
            user: current_user,
            duuid: duuid,
            pfm_identity: identity,
            name: name,
            target: target,
            source: source,
            data: data,
            ip_address: request_ip
          )
        if product_test_name.present?
          ProductTests::EventTracker.new(
            product_test_name: product_test_name,
            event: name,
            user: current_user,
            interaction: data[:interaction],
            data: data
          ).process
        end
        OpenStruct.new(ok: e.save ? true : false)
      else
        OpenStruct.new(ok: false)
      end
    end

    def global_id_cookie
      cookies['zeta_glob_id']
    end
  end
end
