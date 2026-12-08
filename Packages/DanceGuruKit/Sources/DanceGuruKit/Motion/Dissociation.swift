/// How far her chest may turn from her pelvis, and her pelvis from where her feet put it (DG-138, round 14 ruling T4,
/// agent-notes/research-r14.md).
///
/// The solver derives the pelvis yaw from the feet (`CouplePoseSolver.solved`) and the chest yaw from the step's
/// torso. With straight steps in the giro the two can sit more than a quarter turn apart, which no trunk can twist.
/// The trunk to pelvis twist is held to `chestFromPelvis`: Myers et al. 2008 measured the maximum torso to pelvis
/// separation of golfers at 45.6 to 61.8 deg (group means, the highest group the elite players), and Montgomery's
/// review gives 41 to 81 deg maximum (https://chs.uky.edu/sites/default/files/2023-12/Myers_2008_Role%20of%20upper%20torso%20and%20pelvis%20during%20golf%20swing.pdf,
/// https://openrepository.aut.ac.nz/bitstreams/d0dcc8f9-762b-4d35-8004-d5a88955e17d/download). Beyond that the pelvis
/// turns toward the chest on the standing femur, by at most `pelvisTowardChest`; that amount has no source. It is
/// measured from where the feet put the pelvis, the mean of both foot yaws: in this solver the feet set the pelvis,
/// and T4's "from the standing foot" is shorthand for that (main's ruling, 2026-12-08). It holds for both roles, as
/// Myers measured people, not followers. Whatever
/// is left turns the chest away from facing the partner, which the sources allow: "chest facing the leader as much as
/// possible" (https://fredosaurus.com/tango/giro/) and "you do not need to face each other all the time" (Octavio and
/// Ines, https://www.youtube.com/watch?v=3rRMGYbGHu8).
///
/// Below the cap nothing changes, so the dissociation of the ochos (45 deg) is kept as the feet give it. Both limits
/// are rounded over `ease` degrees (a quadratic smooth minimum, as `CouplePoseSolver.softMin`), so neither yaw's
/// rate jumps where a limit takes over (DG-41). Rounding never lets either limit be passed.
enum Dissociation {
    /// The most the chest turns from the pelvis, degrees (Myers 2008: the top of the highest group mean, 61.8, taken
    /// as 60; inside Montgomery's 41 to 81). A figure may set its own (`Step.chestFromPelvis`): the giro takes 90,
    /// the chest to pelvis hard limit, so her chest comes square on him (round 14 ruling U2, DG-183: "chest facing
    /// the leader as much as possible", https://fredosaurus.com/tango/giro/; Yang's "high degree of dissociation",
    /// https://yangningyuan.blogspot.com/2017/03/dancing-around-man.html).
    static let chestFromPelvis = 60.0
    /// The most the pelvis turns from where the feet put it toward the chest, degrees. Unsourced amount (T4).
    static let pelvisTowardChest = 45.0
    /// The band over which both limits are rounded, degrees. Unsourced tuning.
    static let ease = 10.0

    /// The pelvis and chest yaws, degrees, after the limits: `hips` as the feet put the pelvis, `chest` as the step
    /// turns the chest. The pelvis turns toward the chest only as far as the twist passes `chestFromPelvis`, at most
    /// `pelvisTowardChest`; the chest then comes back to within `chestFromPelvis` of the pelvis. `toward` asks the
    /// pelvis that far toward the chest whatever the twist (`DancerPose.pelvisTowardChest`), never past the chest and
    /// still at most `pelvisTowardChest`; 0, the default, changes nothing.
    static func limited(hips: Double, chest: Double,
                        chestFromPelvis: Double = chestFromPelvis, pelvisTowardChest: Double = pelvisTowardChest,
                        toward: Double = 0)
        -> (hips: Double, chest: Double) {
        let split = CouplePoseSolver.wrap(chest - hips)
        let twist = abs(split), way: Double = split < 0 ? -1 : 1
        // The pelvis takes the twist past the cap, from none to `pelvisTowardChest`, rounded at both ends.
        let past = -CouplePoseSolver.softMin(-(twist - chestFromPelvis), 0, width: ease)
        var turn = CouplePoseSolver.softMin(past, pelvisTowardChest, width: ease)
        if toward > 0 {
            let asked = CouplePoseSolver.softMin(toward, twist, width: ease)
            turn = CouplePoseSolver.softMin(-CouplePoseSolver.softMin(-turn, -asked, width: ease), pelvisTowardChest,
                                            width: ease)
        }
        let left = CouplePoseSolver.softMin(twist - turn, chestFromPelvis, width: ease)
        let newHips = hips + way * turn
        return (CouplePoseSolver.wrap(newHips), CouplePoseSolver.wrap(newHips + way * left))
    }
}
