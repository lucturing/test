) stopprettier

Account.miser.order(:id).map { |a| Pods::Assigner.new(account: a, create_pod_fallback: true).process }

Account.fbo.joint.order(:id).map { |a| Pods::Assigner.new(account: a, create_pod_fallback: false).process }
Account.fbo.individual.order(:id).map { |a| Pods::Assigner.new(account: a, create_pod_fallback: false).process }
