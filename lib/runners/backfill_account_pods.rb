Account.miser.map do |a|
  Pods::Assigner.new(account: a, create_pod_fallback: true).process
end

Account
  .fbo
  .joint
  .map { |a| Pods::Assigner.new(account: a, create_pod_fallback: true).process }
Account
  .fbo
  .individual
  .map { |a| Pods::Assigner.new(account: a, create_pod_fallback: true).process }
