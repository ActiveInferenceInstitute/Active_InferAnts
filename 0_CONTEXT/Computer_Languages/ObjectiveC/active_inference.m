/**
 * Active Inference Implementation in Objective-C
 *
 * Perception minimizes variational free energy and planning minimizes expected
 * free energy, as defined in ../FREE_ENERGY.md.
 */
#import <Foundation/Foundation.h>
#include <math.h>
#include <stdio.h>

@interface ActiveInferenceAgent : NSObject {
    NSArray *_beliefs, *_prior, *_A, *_B, *_C;
}
@property (nonatomic, copy) NSArray *beliefs;
@property (nonatomic, copy) NSArray *prior;
/** P(o|s), one row per observation */
@property (nonatomic, copy) NSArray *A;
/** Per action: probability of staying, and of moving to the next state */
@property (nonatomic, copy) NSArray *B;
/** Log preferences over observations */
@property (nonatomic, copy) NSArray *C;
- (void)updateBeliefsWithObservation:(int)obs;
- (double)variationalFreeEnergyForObservation:(int)obs;
- (NSArray *)predictBeliefsForAction:(int)action;
- (double)expectedFreeEnergyForAction:(int)action;
@end

/* Plain accessors: the GNU runtime has no array subscripting. */
static double at(NSArray *values, NSUInteger i) {
    return [[values objectAtIndex:i] doubleValue];
}

static NSArray *row(NSArray *matrix, NSUInteger i) {
    return [matrix objectAtIndex:i];
}

@implementation ActiveInferenceAgent
@synthesize beliefs = _beliefs, prior = _prior, A = _A, B = _B, C = _C;

- (instancetype)init {
    self = [super init];
    if (self) {
        self.beliefs = @[@0.25, @0.25, @0.25, @0.25];
        self.prior = self.beliefs;
        self.A = @[@[@0.8, @0.1, @0.1, @0.3],
                   @[@0.1, @0.8, @0.1, @0.4],
                   @[@0.1, @0.1, @0.8, @0.3]];
        self.B = @[@[@0.9, @0.1],
                   @[@0.1, @0.9]];
        self.C = @[@0.0, @0.5, @0.0];
    }
    return self;
}

/** Exact posterior q(s) proportional to P(o|s) p(s) */
- (void)updateBeliefsWithObservation:(int)obs {
    NSArray *likelihood = row(self.A, obs - 1);
    double total = 0;
    for (NSUInteger s = 0; s < self.prior.count; s++)
        total += at(likelihood, s) * at(self.prior, s);
    NSMutableArray *posterior = [NSMutableArray array];
    for (NSUInteger s = 0; s < self.prior.count; s++)
        [posterior addObject:@(at(likelihood, s) * at(self.prior, s) / total)];
    self.beliefs = posterior;
}

/** Perception: F = E_q[ln q(s) - ln p(s) - ln P(o|s)] */
- (double)variationalFreeEnergyForObservation:(int)obs {
    double vfe = 0;
    for (NSUInteger s = 0; s < self.beliefs.count; s++) {
        double q = at(self.beliefs, s);
        if (q > 0)
            vfe += q * (log(q) - log(at(self.prior, s))
                        - log(at(row(self.A, obs - 1), s)));
    }
    return vfe;
}

/** q(s'|a) */
- (NSArray *)predictBeliefsForAction:(int)action {
    double stay = at(row(self.B, action - 1), 0);
    double advance = at(row(self.B, action - 1), 1);
    double previous = [[self.beliefs lastObject] doubleValue];
    NSMutableArray *predicted = [NSMutableArray array];
    for (NSNumber *q in self.beliefs) {
        [predicted addObject:@(stay * [q doubleValue] + advance * previous)];
        previous = [q doubleValue];
    }
    return predicted;
}

/** Planning: G(a) = KL[q(o|a) || p(o)] + E_q(s'|a)[H[P(o|s')]] */
- (double)expectedFreeEnergyForAction:(int)action {
    NSArray *predicted = [self predictBeliefsForAction:action];
    double norm = 0;
    for (NSNumber *c in self.C) norm += exp([c doubleValue]);
    double risk = 0, ambiguity = 0;
    for (NSUInteger o = 0; o < self.A.count; o++) {
        double qO = 0;
        for (NSUInteger s = 0; s < predicted.count; s++) {
            double likelihood = at(row(self.A, o), s);
            double p = at(predicted, s);
            qO += likelihood * p;
            ambiguity -= p * likelihood * log(likelihood);
        }
        risk += qO * (log(qO) - (at(self.C, o) - log(norm)));
    }
    return risk + ambiguity;
}
@end

static NSString *formatList(NSArray *values) {
    NSMutableArray *parts = [NSMutableArray array];
    for (NSNumber *v in values)
        [parts addObject:[NSString stringWithFormat:@"%.4f", [v doubleValue]]];
    return [NSString stringWithFormat:@"[%@]", [parts componentsJoinedByString:@", "]];
}

int main(void) {
    NSAutoreleasePool *pool = [[NSAutoreleasePool alloc] init];
    printf("Objective-C Active Inference Demo\n");

    ActiveInferenceAgent *agent = [[[ActiveInferenceAgent alloc] init] autorelease];
    const int observations[] = {1, 2, 3, 1, 2};
    for (int i = 0; i < 5; i++) {
        [agent updateBeliefsWithObservation:observations[i]];
        double vfe = [agent variationalFreeEnergyForObservation:observations[i]];
        NSMutableArray *efe = [NSMutableArray array];
        int best = 1;
        for (int action = 1; action <= (int)agent.B.count; action++) {
            [efe addObject:@([agent expectedFreeEnergyForAction:action])];
            if (at(efe, action - 1) < at(efe, best - 1)) best = action;
        }
        printf("Cycle %d: Observation=%d, VFE=%.4f, EFE=%s, Action=%d, Beliefs=%s\n",
               i + 1, observations[i], vfe, [formatList(efe) UTF8String], best,
               [formatList(agent.beliefs) UTF8String]);
        /* The predicted beliefs become the next prior. */
        agent.prior = [agent predictBeliefsForAction:best];
    }
    [pool drain];
    return 0;
}
