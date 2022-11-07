Account.miser.map { |a| Pods::Assigner.new(account: a).process }

Account.fbo.joint.map { |a| Pods::Assigner.new(account: a).process }
Account.fbo.individual.map { |a| Pods::Assigner.new(account: a).process }
