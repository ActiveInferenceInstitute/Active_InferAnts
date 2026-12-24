// Independent, test-only oracle for conditioning x on y = x + noise.
// This is not the repository's categorical JavaScript agent.
import { readFileSync } from 'node:fs';

const cases = JSON.parse(readFileSync(0, 'utf8'));
const posteriors = cases.map(({ prior_mean, observation, prior_precision, sensory_precision }) => {
    // The axes are independent and H = I. Condition the joint covariance:
    // Cov(x, y) = Var(x), Var(y) = Var(x) + Var(noise).
    const priorVariance = 1 / prior_precision;
    const noiseVariance = 1 / sensory_precision;
    const gain = priorVariance / (priorVariance + noiseVariance);
    return {
        mean: prior_mean.map((mu, axis) => mu + gain * (observation[axis] - mu)),
        variance: prior_mean.map(() => priorVariance - gain * priorVariance),
    };
});
process.stdout.write(JSON.stringify({ runtime: process.version, posteriors }));
