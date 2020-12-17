module Mutations
  class CreateAnalyticsEvent < BaseMutation
    description 'Create an analytics event'

    argument :name, String, required: true
    argument :source, String, required: false
    argument :target, String, required: false
    argument :data, String, required: false
    argument :global_id, String, required: false
    argument :duuid, String, required: false

    field :ok, Boolean, null: false

    def resolve(
      name:,
      source: nil,
      target: 'system',
      data: nil,
      global_id: nil,
      utm_data: {},
      duuid: nil
    )
      if current_user
        identity = current_user.reportable_identity
        if duuid
          unless current_user.device_registrations.exists?(duuid: duuid)
            current_user.device_registrations.create(duuid: duuid)
          end
        end
      elsif global_id.present? || global_id_cookie.present?
        identity =
          PfmIdentity.find_by(global_id: (global_id || global_id_cookie))
      end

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
            data: JSON.parse(data || '{}').with_indifferent_access,
            ip_address: request_ip
          )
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
