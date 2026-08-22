//  SPDX-License-Identifier: MIT

pragma solidity ^0.8.18;

contract savingvault{
    error GoalAlreadyExits(); //fiers when a user tries to create a second goal
    error NoActiveGoal(); // fiers when a user tries to deposit without agoal
    error ZeroTarget(); // fiers when a user tries to create a goal with no target 
    error ZeroDeposit(); // fiers when a user tries to deposit nothing
    error ToEarlyToWithdraw(); // fiers when a user tries to withdraw before the deadline
    error NothingToWithdraw(); // fiers when a user tries to withdraw nothing
    struct SavingsGoal{ 
        uint256 targetAmount; // how much in wei the user want to save
        uint256 savedAmount; // how much in wei the user want to save
        uint256 unlockTime; // timestamp when withdrawal is allowed
        bool exists; // true once a goal has been created
}
    mapping(address => SavingsGoal) private goals;
     // mapping each wallet address to their saving gaol
     // every user gets an independent entry
     event GoalCreated(address indexed user,uint256 targetAmount,uint256 unlockTime);
     event Deposit(address indexed user,uint256 amount, uint256 newSavedAmount);
     event Withdrawal(address indexed user,uint256 amount);

     modifier onlyWithGoal(){
        if (!goals[msg.sender].exists) revert NoActiveGoal();
        _;
        // check if the user has an active saving goal
        // if not revert
         
     }
     // function: let a user open one saving goal with a target and lock a time
     // goal amount in wei (e.g 0.1ETH = 1000000000000000000)
      function createGoal(uint256 targetAmount,uint256 LockDurationSeconds) external {
        // rule one:one active goal per address
        if (goals[msg.sender].exists) revert GoalAlreadyExits();
        // rule two: goal with a zero target makes no sense
        if (targetAmount == 0) revert ZeroTarget();
        // write a brand new savingsgoal structs into a storage for msg.sender.
        goals[msg.sender] = SavingsGoal({
            targetAmount: targetAmount,
            savedAmount: 0,
            unlockTime: block.timestamp + LockDurationSeconds,
            exists: true
        });
        emit GoalCreated(msg.sender,targetAmount,block.timestamp + LockDurationSeconds); 
      }
      // function to depodit money
      // letting a user add eth to their existing goal
      function deposit() external payable onlyWithGoal {
        if (msg.value == 0) revert ZeroDeposit();// reject empty deposit
        goals[msg.sender].savedAmount += msg.value; // adding eth to their total
        emit Deposit(msg.sender, msg.value, goals[msg.sender].savedAmount);
        }
        // function to withdraw money
        // letting a user withdraw eth from their existing goal
        function withdraw() external onlyWithGoal {
          // "storage" pointer: changes made through goal
          // to the users entry in the goals  mapping (not a copy)
          SavingsGoal storage goal = goals[msg.sender];
          if (block.timestamp < goal.unlockTime) revert ToEarlyToWithdraw(); // still locked
          if (goal.savedAmount == 0)revert NothingToWithdraw(); // nothing to send
          uint256 amount = goal.savedAmount; // remember how much to send before reseting 

          // rsest balance to 0 before sending Eth
          // withdraw again before this line runs
          goal.savedAmount = 0;

          // send eth using call
          // it forwards enough gas to work any recipient including wallet
          (bool success, ) = msg.sender.call{value: amount}("");
          require(success, "Withdraw failed"); // roll back everything if the send fails
          emit Withdrawal(msg.sender, amount);
        }
        // view funtions
        // notice all details of a given users goal in one call
        function getGoal(address user) external view returns (
          uint256 targetAmount,
          uint256 savedAmount,
          uint256 unlockTime,
          bool exists

        ){
          SavingsGoal memory goal = goals[user]; // memory is tempoary read only
          return (goal.targetAmount, goal.savedAmount, goal.unlockTime, goal.exists);

        }
        // retuens how much in wei the user needs to his the target.
        function getRemainingAmount(address user) external view returns (uint256) {
          SavingsGoal memory goal = goals[user];
          if (goal.targetAmount <= goal.savedAmount) 
          return 0; // nothing left to svae
          return goal.targetAmount - goal.savedAmount;
        }
        // returns true if goal exists , unlocktime has passed and balance > 0.
        function canWithdraw(address user) external view returns (bool) {
          SavingsGoal memory goal = goals[user];
          return goal.exists && block.timestamp >= goal.unlockTime && goal.savedAmount > 0;
        }

      

      
     

}
