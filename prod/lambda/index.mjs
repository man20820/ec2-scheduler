import { EC2Client, DescribeInstancesCommand, StartInstancesCommand, StopInstancesCommand } from "@aws-sdk/client-ec2";

const ec2 = new EC2Client();

export const handler = async (event) => {
  const action = event.action; // "start" or "stop"
  const projectTag = process.env.PROJECT_TAG || "tes12345";

  console.log(`Action: ${action}, Project Tag: ${projectTag}`);

  // Find instances with the matching Project tag
  const describeParams = {
    Filters: [
      {
        Name: "tag:Project",
        Values: [projectTag],
      },
      {
        Name: "instance-state-name",
        Values: action === "stop" ? ["running"] : ["stopped"],
      },
    ],
  };

  const describeResult = await ec2.send(new DescribeInstancesCommand(describeParams));

  const instanceIds = [];
  for (const reservation of describeResult.Reservations || []) {
    for (const instance of reservation.Instances || []) {
      instanceIds.push(instance.InstanceId);
    }
  }

  if (instanceIds.length === 0) {
    console.log(`No instances found to ${action}.`);
    return {
      statusCode: 200,
      body: `No instances to ${action}.`,
    };
  }

  console.log(`Instances to ${action}: ${instanceIds.join(", ")}`);

  if (action === "stop") {
    await ec2.send(new StopInstancesCommand({ InstanceIds: instanceIds }));
    console.log(`Successfully stopped instances: ${instanceIds.join(", ")}`);
  } else if (action === "start") {
    await ec2.send(new StartInstancesCommand({ InstanceIds: instanceIds }));
    console.log(`Successfully started instances: ${instanceIds.join(", ")}`);
  } else {
    throw new Error(`Invalid action: ${action}. Must be "start" or "stop".`);
  }

  return {
    statusCode: 200,
    body: `Successfully performed ${action} on instances: ${instanceIds.join(", ")}`,
  };
};
